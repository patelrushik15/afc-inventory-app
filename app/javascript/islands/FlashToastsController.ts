import { toast } from "sonner"
import { TOASTER_ID } from "./FlashToasts"
import IslandController from "./IslandController"

// The layout mounts the Toaster once, in a data-turbo-permanent element, so Sonner's polite live region already
// exists when a message arrives. Each response's message comes separately, in a [data-flash-toast] element that
// Turbo leaves out of its page cache, so Back does not replay it.
export default class FlashToastsController extends IslandController {
  connect() {
    super.connect()
    document.addEventListener("turbo:load", this.deliver)
  }

  // Turbo moves a permanent element into each new page, so Stimulus disconnects and reconnects it during every
  // visit. Turbo Mount keeps the Toaster mounted through that move.
  disconnect() {
    document.removeEventListener("turbo:load", this.deliver)
    super.disconnect()
  }

  get componentProps() {
    return { ...super.componentProps, onReady: this.ready }
  }

  ready = () => {
    this.showEnhanced()
    this.deliver()
  }

  // Turbo restores this live element into cached pages, so the Toaster stays mounted for the snapshot.
  beforeCache = () => {}

  // The delivered marker lives on the message element, so this long-lived controller keeps no history.
  deliver = () => {
    if (this.element.getAttribute("data-island-enhanced") !== "true") return

    document.querySelectorAll<HTMLElement>("[data-flash-toast]").forEach((message) => {
      const id = message.dataset.flashToast
      const text = message.dataset.flashToastText
      if (!id || !text) return
      if (message.dataset.flashToastDelivered !== id) {
        message.dataset.flashToastDelivered = id
        toast.success(text, { id, toasterId: TOASTER_ID })
      }
      message.querySelector("[data-transient-message]")?.remove()
    })
  }
}
