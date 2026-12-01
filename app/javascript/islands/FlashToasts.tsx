import { Toaster } from "../components/ui/sonner"

type Props = {
  label: string
  dismissLabel: string
}

export const TOASTER_ID = "application-flash"

export default function FlashToasts({ label, dismissLabel }: Props) {
  return (
    <Toaster
      id={TOASTER_ID}
      position="bottom-right"
      duration={8000}
      visibleToasts={1}
      closeButton
      containerAriaLabel={label}
      toastOptions={{ closeButtonAriaLabel: dismissLabel }}
      offset={{ bottom: "max(1.5rem, env(safe-area-inset-bottom))", right: "1.5rem" }}
      mobileOffset={{ bottom: "max(1rem, env(safe-area-inset-bottom))", left: "1rem", right: "1rem" }}
    />
  )
}
