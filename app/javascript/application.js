// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import "./controllers"
import { application } from "./controllers/application"
import { registerIslands } from "./islands/register"

registerIslands(application)

// Same-page #fragment links trip two upstream bugs, and each listener below
// works around one. Whenever you upgrade Turbo or Hotwire Native, check both
// issues and delete the listener whose bug a release has fixed.
//
// Turbo 8.0.21-8.0.23 turn every such link into a full visit that re-renders
// the page, because the check reads the resolved href, which never starts with
// "#" (hotwired/turbo#1540, fixed on Turbo's main by reading the attribute).
// Hand the link back to the browser, as that fix does.
document.addEventListener("turbo:click", (event) => {
  if (event.target.getAttribute("href")?.startsWith("#")) event.preventDefault()
})

// Hotwire Native iOS routes a link's same-document navigation as a new visit,
// pushing a second copy of the page (hotwired/hotwire-native-ios#264). In the
// app, reach the target without navigating. This listens to the click itself:
// once Turbo's fix ships, Turbo no longer dispatches turbo:click for these.
document.addEventListener("click", (event) => {
  if (event.defaultPrevented || document.body.dataset.hotwireNativeApp !== "true") return
  const link = event.target.closest?.('a[href^="#"]')
  const target = link && document.getElementById(decodeURIComponent(link.getAttribute("href").slice(1)))
  if (!target) return

  event.preventDefault()
  target.scrollIntoView()
  target.focus({ preventScroll: true })
})

document.addEventListener("turbo:load", () => {
  document.documentElement.removeAttribute("data-turbo-not-loaded")
  document.documentElement.removeAttribute("data-turbo-loading")
})

document.addEventListener("turbo:submit-start", (event) => {
  if (!(event.target instanceof Element)) return
  if (event.target.closest("turbo-frame")) return

  document.documentElement.setAttribute("data-turbo-loading", "true")
})

document.addEventListener("turbo:submit-end", (event) => {
  if (!event.detail.fetchResponse?.redirected) {
    document.documentElement.removeAttribute("data-turbo-loading")
  }
})
