import { Controller } from "@hotwired/stimulus"

// Closes a <details> menu on Escape or a click elsewhere. The browser handles opening it.
export default class extends Controller {
  close(event) {
    if (!this.element.contains(event.target)) this.element.open = false
  }

  escape() {
    if (!this.element.open) return

    this.element.open = false
    this.element.querySelector("summary").focus()
  }
}
