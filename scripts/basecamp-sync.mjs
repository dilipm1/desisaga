#!/usr/bin/env node
/**
 * Basecamp Sync Script
 *
 * Pushes the canonical machine-readable backlog (`data/backlog.json`) into the
 * Basecamp "DesiSaga" project as to-do lists (Epics) + to-dos (stories).
 *
 * Usage:
 *   node scripts/basecamp-sync.mjs
 *   node scripts/basecamp-sync.mjs --dry-run     # preview only
 *   node scripts/basecamp-sync.mjs --force       # recreate duplicates
 */

import { readFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = dirname(fileURLToPath(import.meta.url));

function loadEnv() {
  const envPath = join(__dirname, "..", ".env");
  if (!existsSync(envPath)) return;
  const lines = readFileSync(envPath, "utf-8").split(/\r?\n/);
  for (const line of lines) {
    const m = line.match(/^\s*([A-Z0-9_]+)=(.*)\s*$/);
    if (!m || process.env[m[1]]) continue;
    let val = m[2].trim();
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1);
    }
    process.env[m[1]] = val;
  }
}
loadEnv();

const ACCOUNT_ID = process.env.BASECAMP_ACCOUNT_ID;
const ACCESS_TOKEN = process.env.BASECAMP_ACCESS_TOKEN;
const PROJECT_NAME = process.env.BASECAMP_PROJECT_NAME || "DesiSaga";
const CONTACT_EMAIL = process.env.BASECAMP_CONTACT_EMAIL || "ops@desisaga.com";
const BASE_URL = `https://3.basecampapi.com/${ACCOUNT_ID}`;

const DRY_RUN = process.argv.includes("--dry-run");
const SKIP_EXISTING = !process.argv.includes("--force");

function log(...args) {
  console.log("[basecamp-sync]", ...args);
}

function logError(...args) {
  console.error("[basecamp-sync]", ...args);
}

async function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function parseNextLink(linkHeader) {
  if (!linkHeader) return null;
  const match = linkHeader.match(/<([^>]+)>;\s*rel="next"/);
  return match ? match[1] : null;
}

async function apiRequest(path, options = {}, attempt = 0) {
  const url = path.startsWith("http") ? path : `${BASE_URL}${path}`;
  const res = await fetch(url, {
    ...options,
    signal: AbortSignal.timeout(15000),
    headers: {
      Authorization: `Bearer ${ACCESS_TOKEN}`,
      "User-Agent": `DesiSaga Backlog Sync (${CONTACT_EMAIL})`,
      "Content-Type": "application/json",
      Accept: "application/json",
      ...options.headers,
    },
  });

  if (res.status === 429 && attempt < 3) {
    const retryAfter = Number(res.headers.get("retry-after") || 5);
    await sleep(retryAfter * 1000);
    return apiRequest(path, options, attempt + 1);
  }

  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Basecamp API error ${res.status} ${res.statusText}: ${body}`);
  }

  const data = res.status === 204 ? null : await res.json();
  return { data, nextUrl: parseNextLink(res.headers.get("link")) };
}

async function api(path, options = {}) {
  const { data } = await apiRequest(path, options);
  return data;
}

async function apiPaginated(path) {
  const results = [];
  let next = path;
  while (next) {
    const { data, nextUrl } = await apiRequest(next);
    if (Array.isArray(data)) results.push(...data);
    next = nextUrl;
  }
  return results;
}

function loadBacklog() {
  const path = join(__dirname, "..", "data", "backlog.json");
  return JSON.parse(readFileSync(path, "utf-8"));
}

async function findProject() {
  const projects = await apiPaginated("/projects.json");
  const project = projects.find((p) => p.name === PROJECT_NAME);
  if (!project) {
    throw new Error(
      `Basecamp project "${PROJECT_NAME}" not found. Available: ${projects.map((p) => p.name).join(", ")}`
    );
  }
  return project;
}

async function getTodoset(projectId) {
  const project = await api(`/projects/${projectId}.json`);
  const todoset = (project.dock || []).find((d) => d.name === "todoset");
  if (!todoset) throw new Error("No To-dos (todoset) tool found in the project dock.");
  return todoset;
}

async function getTodoLists(projectId, todosetId) {
  return apiPaginated(`/buckets/${projectId}/todosets/${todosetId}/todolists.json`);
}

async function getAllTodos(projectId, todoListId) {
  const base = `/buckets/${projectId}/todolists/${todoListId}/todos.json`;
  const [active, completed] = await Promise.all([
    apiPaginated(base),
    apiPaginated(`${base}?completed=true`),
  ]);
  return [...active, ...completed];
}

function escapeHtml(text) {
  return String(text ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function buildTodoDescription(story) {
  const lines = [
    `<p><strong>Story:</strong> ${escapeHtml(story.story)}</p>`,
    `<p><strong>Priority:</strong> ${escapeHtml(story.priority)}</p>`,
    `<p><strong>Graph nodes:</strong> ${escapeHtml(story.graph_nodes)}</p>`,
  ];
  if (story.human_gate) {
    lines.push(`<p><strong>Human gate:</strong> ${escapeHtml(story.human_gate)}</p>`);
  }
  const criteria = Array.isArray(story.acceptance_criteria) ? story.acceptance_criteria : [];
  if (criteria.length > 0) {
    lines.push("<p><strong>Acceptance criteria:</strong></p>", "<ul>");
    for (const ac of criteria) {
      lines.push(`<li>${escapeHtml(ac)}</li>`);
    }
    lines.push("</ul>");
  }
  lines.push(`<p><em>Source: <code>data/backlog.json</code> · ID: ${escapeHtml(story.id)}</em></p>`);
  return lines.join("\n");
}

async function syncEpic(project, todoset, existingLists, epic) {
  const listName = `${epic.id}: ${epic.title}`;
  let list = existingLists.find((l) => l.title === listName);

  if (!list) {
    if (DRY_RUN) {
      log(`[dry-run] would create to-do list: "${listName}"`);
      list = { id: null, title: listName };
    } else {
      list = await api(`/buckets/${project.id}/todosets/${todoset.id}/todolists.json`, {
        method: "POST",
        body: JSON.stringify({
          name: listName,
          description: `<p><strong>Graph:</strong> ${escapeHtml(epic.graph)}</p><p>${escapeHtml(epic.description || "")}</p>`,
        }),
      });
      log(`created to-do list: "${listName}" (id=${list.id})`);
      await sleep(250);
    }
  } else {
    log(`found existing to-do list: "${listName}" (id=${list.id})`);
  }

  const existingTodos = list.id ? await getAllTodos(project.id, list.id) : [];

  for (const story of epic.stories || []) {
    const todoTitle = `${story.id}: ${story.title}`;
    const exists = existingTodos.some((t) => (t.content || "").startsWith(`${story.id}:`));

    if (exists && SKIP_EXISTING) {
      log(`  skipped existing to-do: ${todoTitle}`);
      continue;
    }

    if (DRY_RUN) {
      log(`[dry-run] would create to-do: "${todoTitle}"`);
      continue;
    }

    await api(`/buckets/${project.id}/todolists/${list.id}/todos.json`, {
      method: "POST",
      body: JSON.stringify({
        content: todoTitle,
        description: buildTodoDescription(story),
      }),
    });
    log(`  created to-do: ${todoTitle}`);
    await sleep(250);
  }
}

async function main() {
  if (!ACCOUNT_ID || !/^\d+$/.test(ACCOUNT_ID) || !ACCESS_TOKEN) {
    logError("Missing or invalid BASECAMP_ACCOUNT_ID (numeric) or BASECAMP_ACCESS_TOKEN env vars.");
    logError("Copy .env.example → .env and fill in credentials.");
    process.exit(1);
  }

  const backlog = loadBacklog();
  log(`loaded backlog: ${(backlog.epics || []).length} epics`);

  const project = await findProject();
  log(`found Basecamp project: ${project.name} (id=${project.id})`);

  const todoset = await getTodoset(project.id);
  log(`found To-dos tool (todoset id=${todoset.id}, enabled=${todoset.enabled})`);

  const existingLists = await getTodoLists(project.id, todoset.id);
  log(`found ${existingLists.length} existing to-do lists`);

  for (const epic of backlog.epics || []) {
    await syncEpic(project, todoset, existingLists, epic);
  }

  log("sync complete.");
}

main().catch((err) => {
  logError(err.message);
  process.exit(1);
});
