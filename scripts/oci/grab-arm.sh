#!/usr/bin/env bash
# grab-arm.sh — relentless, polite retry loop for an Oracle Cloud Always Free A1 (ARM) instance.
#
# Usage (non-blocking):
#   nohup scripts/oci/grab-arm.sh >> scripts/oci/hunt.log 2>&1 &
#
# Env overrides (OCPUS+MEMORY_GB together pin ONE size, disabling alternation):
#   OCPUS=2 MEMORY_GB=12 RETRY_SECONDS=420 SHAPE=VM.Standard.A1.Flex PROFILE=DEFAULT
set -uo pipefail

PIN_OCPUS="${OCPUS:-}"
PIN_MEMORY_GB="${MEMORY_GB:-}"
ALT_SIZES=("2 12" "1 6")
SHAPE="${SHAPE:-VM.Standard.A1.Flex}"
RETRY_SECONDS="${RETRY_SECONDS:-420}"
PROFILE="${PROFILE:-DEFAULT}"
OS_NAME="Canonical Ubuntu"
OS_VER="24.04"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PID_FILE="${SCRIPT_DIR}/hunt.pid"
LOCK_FILE="${SCRIPT_DIR}/hunt.lock"
IP_FILE="${SCRIPT_DIR}/arm-instance-ip.txt"
CLOUD_INIT="${SCRIPT_DIR}/cloud-init.yaml"
SSH_KEY_PATH="${HOME}/.ssh/id_ed25519.pub"
OCI_CONFIG="${HOME}/.oci/config"

log() { echo "[$(date '+%F %T')] $*"; }

# Prevent concurrent runs via flock
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  log "Another grab-arm.sh instance is already running — exiting."
  exit 0
fi

OUT=""
ERR=""
cleanup() {
  rm -f "$PID_FILE" ${OUT:+"$OUT"} ${ERR:+"$ERR"}
}
echo $$ > "$PID_FILE"
trap cleanup EXIT

if [ ! -f "$OCI_CONFIG" ]; then
  log "FATAL: OCI config not found at ${OCI_CONFIG}"; exit 1
fi
if [ ! -f "$SSH_KEY_PATH" ]; then
  log "FATAL: SSH public key not found at ${SSH_KEY_PATH}"; exit 1
fi

OCI=(oci --profile "$PROFILE")

# Parse tenancy strictly from the active [$PROFILE] section
COMPARTMENT_OCID=$(awk -v prof="$PROFILE" '
  /^\[/ { in_sec = ($0 == "[" prof "]"); next }
  in_sec && /^[[:space:]]*tenancy[[:space:]]*=/ {
    sub(/^[^=]*=/, ""); gsub(/[[:space:]\r]/, ""); print; exit
  }
' "$OCI_CONFIG")
if [ -z "${COMPARTMENT_OCID}" ]; then
  log "FATAL: could not resolve tenancy OCID for profile [${PROFILE}] from ${OCI_CONFIG}"; exit 1
fi
log "Compartment: ${COMPARTMENT_OCID}"

REGION=$("${OCI[@]}" iam region-subscription list --query 'data[0]."region-name"' --raw-output) || {
  log "FATAL: failed to query OCI home region"; exit 1
}
if [ -z "${REGION}" ] || [ "${REGION}" = "null" ]; then
  log "FATAL: empty home region returned by OCI"; exit 1
fi
log "Home region: ${REGION}"
export OCI_CLI_REGION="${REGION}"

ADS=$("${OCI[@]}" iam availability-domain list --all | python3 -c \
  "import json,sys; print('\n'.join(ad['name'] for ad in json.load(sys.stdin)['data']))") || {
  log "FATAL: failed to list Availability Domains"; exit 1
}
readarray -t AD_LIST <<< "$ADS"
if [ "${#AD_LIST[@]}" -eq 0 ] || [ -z "${AD_LIST[0]}" ]; then
  log "FATAL: no Availability Domains returned"; exit 1
fi
log "Availability domains: ${AD_LIST[*]}"

# ── Pick latest Ubuntu 24.04 ARM image ────────────────────────────────────────
IMAGE_OCID=$("${OCI[@]}" compute image list --compartment-id "$COMPARTMENT_OCID" \
  --operating-system "$OS_NAME" --operating-system-version "$OS_VER" \
  --shape "$SHAPE" --sort-by TIMECREATED --sort-order DESC --all \
  --query 'data[0].id' --raw-output)
case "${IMAGE_OCID}" in
  ocid1.image.*) log "Image: ${IMAGE_OCID}" ;;
  *)
    log "FATAL: no Ubuntu ${OS_VER} image found for ${SHAPE} (got: ${IMAGE_OCID:-<empty>})"
    exit 1 ;;
esac

# ── Bootstrap networking (find-or-create) ────────────────────────────────────
SUBNET_OCID=$("${OCI[@]}" network subnet list --compartment-id "$COMPARTMENT_OCID" --all \
  --query 'data[0].id' --raw-output 2>/dev/null || true)

if [ -z "${SUBNET_OCID}" ] || [ "${SUBNET_OCID}" = "null" ]; then
  log "No subnet found — creating VCN stack…"
  VCN_ID=$("${OCI[@]}" network vcn create --compartment-id "$COMPARTMENT_OCID" \
    --display-name desisaga-vcn --cidr-blocks '["10.0.0.0/16"]' --dns-label desisagavcn \
    --query 'data.id' --raw-output)
  IGW_ID=$("${OCI[@]}" network internet-gateway create --compartment-id "$COMPARTMENT_OCID" \
    --vcn-id "$VCN_ID" --display-name desisaga-igw --is-enabled true \
    --query 'data.id' --raw-output)
  RT_ID=$("${OCI[@]}" network vcn get --vcn-id "$VCN_ID" \
    --query 'data."default-route-table-id"' --raw-output)
  "${OCI[@]}" network route-table update --rt-id "$RT_ID" --force \
    --route-rules "[{\"destination\":\"0.0.0.0/0\",\"destinationType\":\"CIDR_BLOCK\",\"networkEntityId\":\"${IGW_ID}\"}]" > /dev/null
  SL_ID=$("${OCI[@]}" network vcn get --vcn-id "$VCN_ID" \
    --query 'data."default-security-list-id"' --raw-output)
  "${OCI[@]}" network security-list update --security-list-id "$SL_ID" --force \
    --ingress-security-rules '[{"protocol":"6","source":"0.0.0.0/0","tcpOptions":{"destinationPortRange":{"min":22,"max":22}}},{"protocol":"6","source":"0.0.0.0/0","tcpOptions":{"destinationPortRange":{"min":80,"max":80}}},{"protocol":"6","source":"0.0.0.0/0","tcpOptions":{"destinationPortRange":{"min":443,"max":443}}}]' > /dev/null
  SUBNET_OCID=$("${OCI[@]}" network subnet create --compartment-id "$COMPARTMENT_OCID" \
    --vcn-id "$VCN_ID" --display-name desisaga-public --cidr-block 10.0.1.0/24 \
    --query 'data.id' --raw-output)
  log "Created VCN ${VCN_ID} + subnet ${SUBNET_OCID} + IGW + route + 22/80/443 security list"
else
  log "Reusing existing subnet ${SUBNET_OCID}"
  RT_CHECK=$("${OCI[@]}" network subnet get --subnet-id "$SUBNET_OCID" \
    --query 'data."route-table-id"' --raw-output 2>/dev/null || true)
  if [ -n "${RT_CHECK}" ] && [ "${RT_CHECK}" != "null" ]; then
    HAS_ROUTE=$("${OCI[@]}" network route-table get --rt-id "$RT_CHECK" \
      --query 'length(data."route-rules"[?destination==`0.0.0.0/0`])' --raw-output 2>/dev/null || echo 0)
    [ "${HAS_ROUTE:-0}" -ge 1 ] 2>/dev/null || log "⚠️  WARNING: subnet route table has no 0.0.0.0/0 route — instance would be unreachable!"
  fi
fi

# ── The hunt ──────────────────────────────────────────────────────────────────
ROUND=0
while true; do
  ROUND=$((ROUND + 1))
  if [ -n "$PIN_OCPUS" ] && [ -n "$PIN_MEMORY_GB" ]; then
    CUR_OCPUS="$PIN_OCPUS"; CUR_MEM="$PIN_MEMORY_GB"
  else
    read -r CUR_OCPUS CUR_MEM <<< "${ALT_SIZES[$(( (ROUND - 1) % ${#ALT_SIZES[@]} ))]}"
  fi
  for AD in "${AD_LIST[@]}"; do
    EXISTING=$("${OCI[@]}" compute instance list --compartment-id "$COMPARTMENT_OCID" --all \
      --query "data[?\"availability-domain\"=='${AD}' && \"display-name\"=='desisaga-arm' && (\"lifecycle-state\"=='RUNNING' || \"lifecycle-state\"=='PROVISIONING' || \"lifecycle-state\"=='STARTING')].id" \
      --raw-output 2>/dev/null || true)
    if [ -n "${EXISTING}" ] && [ "${EXISTING}" != "[]" ]; then
      log "Instance already active in ${AD}: ${EXISTING}"
      exit 0
    fi

    log "Round ${ROUND} · trying ${AD} (${CUR_OCPUS} OCPU / ${CUR_MEM} GB)…"
    OUT=$(mktemp); ERR=$(mktemp)
    LAUNCH_ARGS=(--availability-domain "$AD" \
        --compartment-id "$COMPARTMENT_OCID" \
        --shape "$SHAPE" \
        --shape-config "{\"ocpus\":${CUR_OCPUS},\"memoryInGBs\":${CUR_MEM}}" \
        --image-id "$IMAGE_OCID" \
        --subnet-id "$SUBNET_OCID" \
        --assign-public-ip true \
        --display-name desisaga-arm \
        --ssh-authorized-keys-file "$SSH_KEY_PATH")
    if [ -f "$CLOUD_INIT" ]; then
      LAUNCH_ARGS+=(--user-data-file "$CLOUD_INIT")
    fi
    if "${OCI[@]}" compute instance launch "${LAUNCH_ARGS[@]}" > "$OUT" 2>"$ERR"; then
      log "🎉 LAUNCHED in ${AD} (${CUR_OCPUS} OCPU / ${CUR_MEM} GB)!"
      [ "$CUR_OCPUS" -lt 2 ] && log "Won at reduced size — upsize later: stop instance → edit shape → 2 OCPU/12 GB → start."
      INSTANCE_OCID=$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("id") or d["data"]["id"])' "$OUT" 2>/dev/null || true)
      if [ -z "${INSTANCE_OCID}" ]; then
        INSTANCE_OCID=$("${OCI[@]}" compute instance list --compartment-id "$COMPARTMENT_OCID" \
          --display-name desisaga-arm --all --query 'data[0].id' --raw-output)
      fi
      log "Instance: ${INSTANCE_OCID}"
      log "Waiting for RUNNING state…"
      for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
        sleep 15
        STATE=$("${OCI[@]}" compute instance get --instance-id "$INSTANCE_OCID" \
          --query 'data."lifecycle-state"' --raw-output 2>/dev/null || echo "?")
        [ "$STATE" = "RUNNING" ] && break
        log "  state: ${STATE}…"
      done
      PUBLIC_IP=""
      for _ in 1 2 3 4 5; do
        PUBLIC_IP=$("${OCI[@]}" compute instance list-vnics --compartment-id "$COMPARTMENT_OCID" \
          --instance-id "$INSTANCE_OCID" --query 'data[0]."public-ip"' --raw-output 2>/dev/null || true)
        [ -n "${PUBLIC_IP}" ] && [ "${PUBLIC_IP}" != "null" ] && break
        log "  waiting for public IP…"; sleep 10
      done
      if [ -z "${PUBLIC_IP}" ] || [ "${PUBLIC_IP}" = "null" ]; then
        log "ERROR: instance ${INSTANCE_OCID} launched but public IP could not be retrieved."
        exit 1
      fi
      log "PUBLIC IP: ${PUBLIC_IP}"
      echo "$PUBLIC_IP" > "$IP_FILE"
      SSH_OK=0
      for attempt in 1 2 3 4 5 6 7 8 9 10; do
        if timeout 5 bash -c "exec 3<>/dev/tcp/${PUBLIC_IP}/22" 2>/dev/null; then SSH_OK=1; break; fi
        log "  probing SSH on ${PUBLIC_IP}:22 (attempt ${attempt}/10)…"; sleep 15
      done
      if [ "$SSH_OK" = "1" ]; then
        log "✅ SSH reachable — instance is genuinely alive."
        SSH_MSG="SSH OK — ready for kamal setup"
      else
        log "⚠️  SSH not reachable yet (cloud-init may still be running) — verify manually."
        SSH_MSG="SSH not confirmed — check iptables/cloud-init"
      fi
      command -v notify-send >/dev/null 2>&1 && \
        notify-send -u critical "🎉 desisaga ARM instance UP" "IP: ${PUBLIC_IP} — ${SSH_MSG}"
      exit 0
    fi

    if grep -qi "out of host capacity\|notavailable\|internal server error" "$ERR"; then
      log "  ${AD}: no ARM capacity yet."
    elif grep -qi "TooManyRequests\|429" "$ERR"; then
      log "  ${AD}: throttled by Oracle (429) — backing off."
    elif grep -qi "LimitExceeded\|QuotaExceeded\|NotAuthorizedOrNotFound" "$ERR"; then
      log "  ${AD}: HARD BLOCK — $(grep -oi 'Service limit[^.]*\|Out of host capacity[^.]*\|NotAuthorized[^.]*' "$ERR" | head -1)"
      grep -i "limit\|quota" "$ERR" | head -2 | sed 's/^/      /'
    else
      log "  ${AD}: unexpected error — $(grep -o '"code": "[^"]*"\|"message": "[^"]*"\|"status": [0-9]*' "$ERR" | tr '\n' ' ')"
    fi
    rm -f "$ERR" "$OUT"; ERR=""; OUT=""
    if [ "$AD" != "${AD_LIST[-1]}" ]; then
      AD_GAP=$((30 + RANDOM % 30))
      sleep "$AD_GAP"
    fi
  done

  if [ $((ROUND % 8)) -eq 0 ]; then
    LONG_PAUSE=$((600 + RANDOM % 600))
    log "Humanizing pause: ${LONG_PAUSE}s (round ${ROUND})…"
    sleep "$LONG_PAUSE"
  fi

  SLEEP=$((RETRY_SECONDS + RANDOM % 90))
  log "Sleeping ${SLEEP}s before round $((ROUND + 1))…"
  sleep "$SLEEP"
done
