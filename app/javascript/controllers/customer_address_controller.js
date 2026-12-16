import { Controller } from "@hotwired/stimulus"

// Fills in the service address when a customer is chosen. An address someone typed is never replaced.
export default class extends Controller {
  static targets = [ "customer", "address" ]

  connect() {
    this.suggested = this.chosenAddress
  }

  suggest() {
    const typed = this.addressTarget.value.trim()
    if (typed === "" || typed === this.suggested) this.addressTarget.value = this.chosenAddress

    this.suggested = this.chosenAddress
  }

  get chosenAddress() {
    return this.customerTarget.selectedOptions[0]?.dataset.address ?? ""
  }
}
