import { Controller } from "@hotwired/stimulus"

// Offers only the times that can still be booked with the chosen technician and date, and suggests an end time when
// the start changes.
// The server checks the times again when the form is saved.
export default class extends Controller {
  static targets = [ "technician", "date", "start", "end" ]
  static values = { length: Number, zone: String, hours: Array, url: String }

  connect() {
    this.starts = [ ...this.startTarget.options ]
    this.ends = [ ...this.endTarget.options ]
    this.startPrompt = this.starts[0].text
    this.windows = [ this.hoursValue ]
    this.rememberLength()
    this.limitTimes()
    if (this.technicianTarget.value) this.refresh()
  }

  disconnect() {
    this.request?.abort()
  }

  // Asks when the technician is free that day. Until one is chosen, or if the answer fails, uses company hours.
  async refresh() {
    this.request?.abort()
    const request = this.request = new AbortController()
    const windows = await this.freeWindows(request.signal)
    if (request.signal.aborted) return

    this.windows = windows
    this.limitTimes()
  }

  async freeWindows(signal) {
    if (!this.technicianTarget.value || !this.dateTarget.value) return [ this.hoursValue ]

    try {
      const url = new URL(this.urlValue.replace(":technician", this.technicianTarget.value), location.href)
      url.searchParams.set("date", this.dateTarget.value)
      const response = await fetch(url, { signal, headers: { Accept: "application/json" } })
      return response.ok ? await response.json() : [ this.hoursValue ]
    } catch {
      return [ this.hoursValue ]
    }
  }

  // Puts every time back before Turbo saves a copy of the page, so the copy starts with full lists.
  showAll() {
    this.request?.abort()
    this.starts[0].text = this.startPrompt
    offer(this.startTarget, this.starts)
    offer(this.endTarget, this.ends)
  }

  limitTimes() {
    const now = this.currentTime()
    const date = this.dateTarget.value
    const withinBookingLimit = !this.dateTarget.validity.rangeOverflow
    const hadStart = this.startTarget.value

    offer(this.startTarget, this.starts.filter(({ value }) =>
      !value || (withinBookingLimit && this.free(value, minutes(value) + 60) && (!date || `${date} ${value}:00` >= now))))
    this.starts[0].text = this.startTarget.length > 1 ? this.startPrompt : "No times available on this day"

    if (hadStart && !this.startTarget.value) this.endTarget.value = ""
    this.limitEnds()
  }

  suggestEnd() {
    this.limitEnds()
    if (!this.startTarget.value) return

    const closing = minutes(this.endTarget.options[this.endTarget.options.length - 1].value)
    const end = Math.min(minutes(this.startTarget.value) + this.lengthValue, closing)
    this.endTarget.value = `${pad(Math.floor(end / 60))}:${pad(end % 60)}`
  }

  rememberLength() {
    const length = minutes(this.endTarget.value) - minutes(this.startTarget.value)
    if (length >= 60) this.lengthValue = length
  }

  // Ends are at least an hour after the chosen start, with the technician free throughout.
  // When no start is chosen, an end that works for any offered start is kept.
  limitEnds() {
    const start = this.startTarget.value
    const starts = start ? [ start ] : [ ...this.startTarget.options ].slice(1).map(({ value }) => value)
    offer(this.endTarget, this.ends.filter(({ value }) =>
      !value || starts.some((from) => minutes(value) >= minutes(from) + 60 && this.free(from, minutes(value)))))
  }

  // Both the start ("09:30") and the end (in minutes) must be inside the same free window.
  free(start, end) {
    return this.windows.some(([ from, to ]) => minutes(from) <= minutes(start) && end <= minutes(to))
  }

  // The company's local time, such as "2026-12-16 11:05:00", whatever time zone this computer uses.
  currentTime() {
    return new Intl.DateTimeFormat("sv-SE", { timeZone: this.zoneValue, dateStyle: "short", timeStyle: "medium" }).format(Date.now())
  }
}

// Replaces a list's options. Keeps the chosen time if it's still offered, and otherwise goes back to the prompt.
function offer(select, options) {
  const chosen = options.find(({ value }) => value === select.value) || options[0]
  select.replaceChildren(...options)
  select.value = chosen.value
}

// "09:30" becomes 570. An empty choice becomes NaN, which fails every comparison above.
function minutes(clock) {
  const [ hours, mins ] = clock.split(":").map(Number)
  return hours * 60 + mins
}

function pad(number) {
  return String(number).padStart(2, "0")
}
