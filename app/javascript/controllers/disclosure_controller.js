import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "button", "panel" ]

  toggle() {
    const expanded = this.panelTarget.hidden
    this.panelTarget.hidden = !expanded
    this.buttonTarget.setAttribute("aria-expanded", String(expanded))
  }
}
