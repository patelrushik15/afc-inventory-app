import { Combobox as ComboboxPrimitive } from "@base-ui/react/combobox"
import { cn } from "cn"
import * as React from "react"
import { Button } from "@/components/ui/button"
import {
  Combobox,
  ComboboxContent,
  ComboboxEmpty,
  ComboboxInput,
  ComboboxItem,
  ComboboxList,
  ComboboxTrigger,
} from "@/components/ui/combobox"
import { Label } from "@/components/ui/label"

type Option = { value: string; label: string }

type Props = {
  name: string
  id: string
  value: string | null
  options: Option[]
  searchUrl?: string | null
  label: string
  error?: string | null
  required: boolean
  disabled: boolean
  copy: {
    placeholder: string
    search: string
    options: string
    empty: string
    clear: string
    searching: string
    searchFailed: string
  }
  onValueChange: (value: string, option?: Option) => void
}

// The server's answer to one query: its matches, or a failed request.
type Answer = { query: string; results: Option[]; failed: boolean }

// Long enough to skip the requests between keystrokes, short enough to feel immediate.
const SEARCH_DELAY_MS = 250

export default function ReferencePicker({
  name,
  id,
  value,
  options,
  searchUrl,
  label,
  error,
  required,
  disabled,
  copy,
  onValueChange,
}: Props) {
  const [open, setOpen] = React.useState(false)
  const [query, setQuery] = React.useState("")
  // Turbo Mount remounts the island when Rails renders new props, so the choice only needs seeding here.
  const [selected, setSelected] = React.useState(
    () => options.find((option) => option.value === String(value ?? "")) ?? null,
  )
  const [answer, resetSearch] = useServerSearch(searchUrl, open, query)
  const trigger = React.useRef<HTMLButtonElement>(null)
  // Only an answer to the text as typed now is listed, so Enter never picks a match for an earlier query.
  const current = searchUrl && answer?.query === query ? answer : null
  const searching = Boolean(searchUrl) && open && !current
  const results = current ? current.results : searchUrl && query ? [] : options
  // A typed search lists only matches, as client filtering would, so the first arrow key reaches a match, not None.
  const offersNone = !required && !(searchUrl && query)
  const items = React.useMemo(
    () => (offersNone ? [{ value: "", label: copy.clear }, ...results] : results),
    [results, offersNone, copy.clear],
  )
  const status = searching ? copy.searching : current?.failed ? copy.searchFailed : null
  const errorId = `${id}_errors`
  const labelId = `${id}_label`

  return (
    <div
      className="field"
      data-island="reference-picker"
      onInvalid={(event) => {
        event.preventDefault()
        trigger.current?.focus()
        setOpen(true)
      }}
    >
      <Label id={labelId} htmlFor={id}>
        {label}
      </Label>
      <Combobox
        name={name}
        items={items}
        value={selected}
        isItemEqualToValue={(item: Option, current: Option) => item.value === current.value}
        filter={searchUrl ? null : undefined}
        required={required}
        disabled={disabled}
        open={open}
        onOpenChange={setOpen}
        onOpenChangeComplete={(isOpen) => {
          if (!isOpen) resetSearch()
        }}
        onInputValueChange={(input) => setQuery(input.trim())}
        // As in Base UI's async search example, server results arrive without a highlight; the arrow keys reach them.
        autoHighlight={!searchUrl}
        onValueChange={(option: Option | null) => {
          const chosen = option?.value ? option : null
          setSelected(chosen)
          onValueChange(chosen?.value ?? "", chosen ?? undefined)
        }}
      >
        <ComboboxTrigger
          id={id}
          ref={trigger}
          aria-labelledby={labelId}
          aria-describedby={error ? errorId : undefined}
          aria-invalid={Boolean(error)}
          render={
            <Button
              type="button"
              variant="outline"
              className={cn("w-full min-w-0 justify-between font-normal", !selected && "text-muted-foreground")}
            />
          }
        >
          <span className="truncate">{selected?.label ?? copy.placeholder}</span>
        </ComboboxTrigger>
        <ComboboxContent
          className="min-w-0 max-w-[calc(100vw-2rem)]"
          aria-label={copy.options}
          aria-busy={searching || undefined}
        >
          <ComboboxInput showTrigger={false} aria-label={copy.search} placeholder={copy.search} />
          {searchUrl && (
            <ComboboxPrimitive.Status>
              {status && <div className="px-2 pt-2 text-sm text-muted-foreground">{status}</div>}
            </ComboboxPrimitive.Status>
          )}
          <ComboboxEmpty>{searching || current?.failed ? null : copy.empty}</ComboboxEmpty>
          <ComboboxList aria-label={copy.options}>
            {(option: Option) => (
              <ComboboxItem key={option.value} value={option}>
                <span className="min-w-0 flex-1 truncate">{option.label}</span>
              </ComboboxItem>
            )}
          </ComboboxList>
        </ComboboxContent>
      </Combobox>
      {error && (
        <p id={errorId} className="field-errors">
          {error}
        </p>
      )}
    </div>
  )
}

// While the popup is open, asks searchUrl for the options matching the typed text. Each new query
// aborts the request before it, so a slow response never replaces a newer one.
function useServerSearch(searchUrl: string | null | undefined, open: boolean, query: string) {
  const [answer, setAnswer] = React.useState<Answer | null>(null)

  React.useEffect(() => {
    if (!searchUrl || !open) return
    const controller = new AbortController()
    const timer = window.setTimeout(
      () => {
        fetchOptions(searchUrl, query, controller.signal).then(
          (results) => {
            if (!controller.signal.aborted) setAnswer({ query, results, failed: false })
          },
          (error: unknown) => {
            if (controller.signal.aborted) return
            setAnswer({ query, results: [], failed: true })
            reportError(error)
          },
        )
      },
      query ? SEARCH_DELAY_MS : 0,
    )
    return () => {
      window.clearTimeout(timer)
      controller.abort()
    }
  }, [searchUrl, open, query])

  const reset = React.useCallback(() => setAnswer(null), [])
  return [answer, reset] as const
}

async function fetchOptions(searchUrl: string, query: string, signal: AbortSignal) {
  const url = new URL(searchUrl, document.baseURI)
  url.searchParams.set("q", query)
  const response = await fetch(url, { headers: { Accept: "application/json" }, signal })
  if (!response.ok) throw new Error(`ReferencePicker search ${url.pathname} answered ${response.status}`)

  const options: { label: unknown; value: unknown }[] = await response.json()
  return options.map((option) => ({ label: String(option.label), value: String(option.value) }))
}
