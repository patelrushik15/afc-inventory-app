import type { Application } from "@hotwired/stimulus"
import type { ComponentType } from "react"
import { TurboMount } from "turbo-mount"
import { registerComponent } from "turbo-mount/react"
import ConfirmSubmit from "./ConfirmSubmit"
import DatePicker from "./DatePicker"
import FlashToasts from "./FlashToasts"
import FlashToastsController from "./FlashToastsController"
import { withIslandBoundary } from "./IslandBoundary"
import IslandController from "./IslandController"
import ReferencePicker from "./ReferencePicker"
import ResponsiveNavigation from "./ResponsiveNavigation"

export function registerIslands(application: Application) {
  const turboMount = new TurboMount({ application })
  registerComponent(
    turboMount,
    "ReferencePicker",
    withIslandBoundary(ReferencePicker) as ComponentType,
    IslandController,
  )
  registerComponent(turboMount, "DatePicker", withIslandBoundary(DatePicker) as ComponentType, IslandController)
  registerComponent(turboMount, "ConfirmSubmit", withIslandBoundary(ConfirmSubmit) as ComponentType, IslandController)
  registerComponent(
    turboMount,
    "ResponsiveNavigation",
    withIslandBoundary(ResponsiveNavigation) as ComponentType,
    IslandController,
  )
  registerComponent(turboMount, "FlashToasts", withIslandBoundary(FlashToasts) as ComponentType, FlashToastsController)
  return turboMount
}
