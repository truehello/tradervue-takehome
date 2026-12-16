import { Controller } from "@hotwired/stimulus"

// Shows the technicians' day under the booking form, and reloads it when the date changes.
export default class extends Controller {
  static targets = [ "date", "frame" ]
  static values = { url: String }

  load() {
    if (!this.dateTarget.value) return

    this.frameTarget.src = `${this.urlValue}?${new URLSearchParams({ date: this.dateTarget.value })}`
  }
}
