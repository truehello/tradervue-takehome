import { Controller } from "@hotwired/stimulus"

// Hides the visit fields and the day's schedule when the job will be scheduled later.
export default class extends Controller {
  static targets = [ "box", "visit" ]

  // Also runs when the page returns from the Back button, where the browser may have kept the tick.
  connect() {
    this.toggle()
  }

  toggle() {
    this.visitTargets.forEach((part) => {
      part.hidden = this.boxTarget.checked
      if (part instanceof HTMLFieldSetElement) part.disabled = this.boxTarget.checked
    })
  }
}
