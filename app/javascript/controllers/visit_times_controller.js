import { Controller } from "@hotwired/stimulus"

// Suggests an end time when the start time changes, keeping the visit the same length.
export default class extends Controller {
  static targets = [ "start", "end" ]
  static values = { length: Number }

  connect() {
    this.rememberLength()
  }

  suggestEnd() {
    if (!this.startTarget.value) return

    const closing = minutes(this.endTarget.options[this.endTarget.options.length - 1].value)
    const end = Math.min(minutes(this.startTarget.value) + this.lengthValue, closing)
    this.endTarget.value = `${pad(Math.floor(end / 60))}:${pad(end % 60)}`
  }

  rememberLength() {
    const length = minutes(this.endTarget.value) - minutes(this.startTarget.value)
    if (length >= 60) this.lengthValue = length
  }
}

// "09:30" becomes 570. An empty choice becomes NaN, which fails every comparison above.
function minutes(clock) {
  const [ hours, mins ] = clock.split(":").map(Number)
  return hours * 60 + mins
}

function pad(number) {
  return String(number).padStart(2, "0")
}
