import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { url: String }

  fallback() {
    if (this.element.dataset.fallbackApplied) return
    this.element.dataset.fallbackApplied = "true"
    if (this.hasUrlValue) {
      this.element.src = this.urlValue
    }
  }
}
