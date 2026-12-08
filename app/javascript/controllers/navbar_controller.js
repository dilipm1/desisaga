import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["openIcon", "closeIcon", "mobileMenu", "toggleButton"]

  connect() {
    this.handleKeydown = (event) => {
      if (event.key === "Escape") this.closeMenu()
    }
    this.handleBeforeCache = () => this.closeMenu()
    document.addEventListener("keydown", this.handleKeydown)
    document.addEventListener("turbo:before-cache", this.handleBeforeCache)
  }

  disconnect() {
    document.removeEventListener("keydown", this.handleKeydown)
    document.removeEventListener("turbo:before-cache", this.handleBeforeCache)
  }

  toggleMenu() {
    const isClosed = this.mobileMenuTarget.classList.contains("hidden")
    if (isClosed) {
      this.openMenu()
    } else {
      this.closeMenu()
    }
  }

  openMenu() {
    this.mobileMenuTarget.classList.remove("hidden")
    if (this.hasOpenIconTarget) this.openIconTarget.classList.add("hidden")
    if (this.hasCloseIconTarget) this.closeIconTarget.classList.remove("hidden")
    if (this.hasToggleButtonTarget) this.toggleButtonTarget.setAttribute("aria-expanded", "true")
  }

  closeMenu() {
    this.mobileMenuTarget.classList.add("hidden")
    if (this.hasOpenIconTarget) this.openIconTarget.classList.remove("hidden")
    if (this.hasCloseIconTarget) this.closeIconTarget.classList.add("hidden")
    if (this.hasToggleButtonTarget) this.toggleButtonTarget.setAttribute("aria-expanded", "false")
  }
}
