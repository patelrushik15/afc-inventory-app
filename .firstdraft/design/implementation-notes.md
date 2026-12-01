# Pantry Ledger implementation notes

Food and household supplies only (pantry, refrigerated, frozen, household). The app never stores medications or
resident records; the census is a head count.

## What First Draft builds

- The working Foundation Plan is `.firstdraft/foundation-plan.json`. Its analysis GapSet lists what Compile leaves
  out or stubs; after Compile it is `.firstdraft/gaps.json` and the README's "Behavior to write". Read those, not a
  copy here.
- Reviewed screens: `sketches/` (board `sketches/board.json`). Review, Plan digest, and analysis are recorded under
  [Selected screens](#selected-screens).

## What is built otherwise

### Progress log (after Compile)
- Written (commit 9125bca): MenuChangeRequest#approve! and ShoppingList#approve! (creates the pending order) with
  Approve buttons for House Manager/Owner; proposes_a_recipe; StockLevel.low_stock and the home Low stock section;
  on-hand updates from inventory logs (Used lowers, Received raises and creates a stock level if missing, a result
  below 0 is refused; Owner edit/delete adjusts by the difference); omitted development seeds fired through events
  (seeded logs use `skip_on_hand_adjustment` so authored on-hand values are not double-counted).
- Decision: deleting a Received log is refused when on hand would go below 0 (its stock was already used).
- First Draft defects fixed in generated specs: recipes create examples signed in a user owning no home (403 under
  the own-homes rule); planned_meals/change_requests create example proposed no recipe (contradicts
  proposes_a_recipe). Test data fixed, assertions kept.
- Written (batch 2, uncommitted): home dashboard (today's meals, waiting for approval for House Manager/Owner,
  census, recent logs, quick actions that open the log form with Used or Received chosen); Meal Served flow
  (`/planned_meals/:id/meal_service/new` → `confirm` → `options` → `usage`, `MealServing` scales and logs through the
  InventoryLog on-hand callbacks in one transaction); weekly menu day-by-meal grid with Request change links and
  `/weekly_menus/:id/print` (print CSS hides the app header and footer); creating a home's weekly menu with a standard
  week copies its standard meals (`WeeklyMenu#save_with_standard_meals`).
- Decisions (batch 2): the Meal Served steps are separate pages that carry the counts (and Edit's rows) in the query
  string, so nothing is stored until Log Usage and every step works without JavaScript; Edit's Add appends a row
  (adding an item already listed logs two entries) and lists the home owner's whole catalog; logging with every row
  removed marks the meal served with no logs; copying a standard week does not require week_of to be a Monday (the grid
  shows dates only for a Monday week). (Superseded in batch 4: Meal Served is today-only, in America/New_York.)
- First Draft defect: the generated home page read the signed-in User's owned_homes once per staff row when a home has
  two or more staff (`rspec ./spec/requests/homes_spec.rb:290` raised Bullet); the staff list now preloads
  `user: :owned_homes`.
- Written (batch 3, uncommitted): shopping list Generate/Regenerate (`PATCH /shopping_lists/:id/generate`, House
  Manager/Owner, drafts only; `ShoppingListGeneration` replaces the lines in one transaction with the list locked) and
  the pure-Ruby `PackOptimizer`; shopping list page per `shopping-list.html` (heading, residents, status badge, lines
  table with need, on hand, packs, order, received). Orders list and order page per `orders.html` (state line, buttons
  only for those allowed, received date badge, cancel reason, an Items table with "12 of 10 received (+2 extra)").
  Order Received (`/purchase_orders/:id/receipt/new` confirm → Log Receipt, or `/receipt/edit` rows → Log Receipt),
  Split Receipt (`/purchase_orders/:id/split_receipt/new`), and Cancel order (`/purchase_orders/:id/cancellation/new`,
  `PurchaseOrder#cancel_with_reason`). `OrderReceipt` logs each row as a Received log linked to the order through the
  InventoryLog on-hand callbacks, raises received quantities, and fires `receive!`/`receive_part!`, all in one
  transaction with the order locked. The seeded Nov 30 eggs line now records its 2 received.
- Decisions (batch 3): Generate is refused with a message when the week has no weekly menu or the home has no census
  on or before week_of (rather than generating from expected usage alone or a census of 0). Each item's need is rounded
  to 2 decimals before the buffer and packs are applied, and the stored `quantity_needed` is that need (before buffer
  and on hand), as in the seeded lines. Only items needed by this week's recipes or with an expected weekly usage are
  considered; an item below its buffer but needed by neither is not restocked by the list (Low stock shows it). The
  history window is the 28 days before the moment of generation, by `served_at`, matching slots by the planned meal's
  day and meal. Planned alternatives are not capped by the census (census 1 with 1 alternative plans 0 main).
  Generated lines are created in recipe/consolidation order.
- Decisions (batch 3, orders): the receipt steps are separate pages; Edit carries its rows (item, quantity, cost) in the
  query string like Meal Served's Edit, so nothing is stored until Log Receipt. Edit's Add lists the home owner's whole
  catalog; an added item that is on the order raises that line's received quantity, one that is not is only logged.
  Logging Edit with every row removed marks the order Received with no logs (as with Meal Served). Order Received
  marks the order Received even when Edit logged less than remaining (the notes' "dish soap changed to 1" example).
  Split Receipt's checkboxes start unchecked (the person checks what arrived; the sketch's single row was shown
  checked). The generated one-click `PATCH /purchase_orders/:id/receive` now logs every remaining line before
  `receive!` (same as Log Receipt), so no path marks an order received without its logs; the generated
  `receive_part` and `cancel` actions are unchanged but their bare buttons are replaced by Split Receipt and the Cancel
  order form (the generated `cancel` still requires a saved reason). Cancel order uses a primary button: the theme's
  destructive button fails the contrast audit.
- Written (batch 4, uncommitted):
  - Time zone (owner decision): `config.time_zone = "Eastern Time (US & Canada)"`. "Today", served_at, log dates,
    report weeks and ranges use Time.zone / Date.current. Meal Served is today-only (owner decision): `PlannedMeal#date`
    places a meal in its menu's week (week_of and the six days after, on the meal's weekday) and `#today?` compares it
    with Date.current; the dashboard shows the button only for today's meals, every Meal Served step redirects other
    days to the dashboard with "Meal Served is only for today's meals. <Meal> is on <date>.", and `MealServing#log`
    refuses them too. Specs travel to Eastern times around midnight and the Nov 1 DST change.
  - Inventory (`/homes/:id/stock_levels`): grouped by storage type (pantry, refrigerated, frozen, household), Low badge,
    Log usage / Log received open the log form with the item and kind (the item only from the home owner's catalog);
    Add item (inline form, catalog items not yet stocked, on hand) and Remove for House Manager/Owner; Remove returns
    to the inventory. The log form is headed "Log usage or items received" with "Logged by <name>".
  - Ordering rules (`/homes/:id/ordering_rules`, Owner only via StockLevelPolicy#manage?): one table of buffer, pack
    size, minimum order, and expected weekly usage; saving validates every row and saves all or none.
  - Staff (`/homes/:id/memberships`): list with role badges, Edit role and an inline Add staff form for the Owner.
  - Home switcher (header, homes the person owns or belongs to, current marked) and a per-home section bar with the
    signed-in person's role; a Reports link in the main navigation.
  - Recipe import (`/homes/:id/recipe_import/new` for a home version, `/recipe_import/new` for a shared recipe):
    `RecipeImport::Fetcher` (http/https only, no credentials in the URL, every resolved address must be public and the
    connection goes to the checked address, ≤3 redirects re-checked, 5 s timeouts, 2 MB limit), `RecipeImport::Parser`
    (JSON-LD Recipe in an object, array, @graph, or mainEntity; HowToStep/HowToSection instructions; recipeYield;
    recipeCategory → meal type), `RecipeImport::IngredientLine` (quantity incl. fractions, unit, name; matched to the
    catalog item whose last word appears in the line, most shared words first), and the `RecipeImport` review form
    model. Remove/Add post back to review without refetching; Save creates the recipe and ingredients in one
    transaction under RecipePolicy#manage? (same as the generated create). Rate limited to 20 reads a minute.
  - Reports (`/reports`): `SupplyReport` (spend total and by storage type, purchases by home and by item, usage by item
    and home, over from/to by logged_on; default this month so far) and `ExpectedUsageReport` (one home, one Monday
    week; `PlannedDiners` is now shared with shopping list generation). Scoped to homes the person can read.
  - Census page (form + history), change request form (meal context line, heading "Request a change"), and recipe
    page (lede and Import from link) brought in line with their sketches. Biome warning fixed (`.dashboard-grid > *`).
- Decisions (batch 4): Report weeks are Monday–Sunday; the week selector offers this week and the 11 before it. The
  expected-usage history window is the 4 weeks before the week's Monday (so a week's estimate does not change as it is
  served), and the census is the latest on or before that Monday, as in generation; with no census, unserved meals have
  no estimate (a note says so). Expected = recipe needs + any stock level's expected weekly usage (as in generation);
  a row is flagged when actual > expected × 1.15 or expected is 0 and actual > 0. Spend counts Received logs with a
  cost; a receipt without a cost counts as a receipt with no spend. Recipe import: a saved recipe goes to its recipe
  page; the unit defaults to the parsed unit, else the matched item's unit; the review form and URL form submit
  without Turbo because the review step renders (nothing is saved) rather than redirects. Inventory and ordering rules
  pages show up to 100 items per page; the Add item select lists up to 200 catalog items. The red "Low" / "Not
  matched" / "over" badges use a fixed red-700 background (the theme's destructive badge fails the contrast audit).
- Not changed (reported to the owner): the generated `PATCH /purchase_orders/:id/receive_part` still moves an order to
  Partially received without logs, because its generated example (`spec/requests/purchase_orders_spec.rb:144`) asserts
  exactly that; no page links to it. The generated `cancel` still requires a reason saved first (batch 3) and is not
  linked; sending it to the Cancel order form instead would change batch-3 examples, so it awaits the owner's choice.

### Home dashboard (custom page, `sketches/home.html`)
Compose the generated Home details page into a dashboard for one home: today's meals (main and alternative) from the
home's current weekly menu, low-stock items, items waiting for approval (menu change requests in Requested and draft
shopping lists, shown only to that home's House Manager and the Owner), census, recent logs, and quick actions.
- Marcus (House Manager, Maple) on Monday, Dec 7, 2026 sees Breakfast Overnight oats / Veggie scrambled eggs, Lunch
  Black bean and rice bowls / Cheesy pasta bake, Dinner Turkey chili (Maple, mild) / Cheesy pasta bake.
- Marcus sees 2 waiting items at Maple (Carlos's meatless-Monday request, the Dec 7 draft list). Carlos (Caregiver)
  sees the request as pending but no Approve button and no draft-approval item.
- Low stock at Maple (on hand at or below buffer): Whole milk, Frozen ground turkey, Laundry detergent. Birch: Dish soap.
  (`stock_level.low_stock` is a stubbed Predicate in the Plan; write the scope `where("on_hand <= buffer_quantity")`.)
- A home switcher lists only homes the person owns or belongs to; Marcus sees Maple and Birch, Carlos only Maple.

### Weekly menu grid, Request change links, and Print (custom views over generated records)
- Show a home's weekly menu as days (Mon–Sun) by meals (breakfast, lunch, dinner, snack), each cell with main and
  alternative recipe and a Request change link to that planned meal's request form.
- Print view (`sketches/print-menu.html`): a printer-friendly table of the same week, any staff member of the home.
- Copy the upcoming week from the standard cycle: creating a home's weekly menu for week W with "Copied from" a
  standard week creates one planned meal per standard meal (same day, meal, main, alternative). Example: Maple week of
  Dec 7 from Week 1 gets 5 planned meals; editing Maple's Monday dinner never changes Week 1 or Birch.
- Which cycle week applies to a date (rotation start date and cycle length) is an open question below.

### Applying an approved menu change (Plan: `owner` transition `menu_change_request.status.approve`)
The Plan states who approves and the timestamp; write the event so approving also replaces the planned meal's main
and/or alternative with the proposed recipes in one transaction. Examples: approving "Monday dinner: Black bean and
rice bowls as main" sets Maple's Monday dinner main to Black bean and rice bowls and leaves the alternative Cheesy pasta
bake; rejecting changes nothing on the meal; Carlos cannot approve (403/hidden button).
- The seeded "approved" request (Tuesday dinner, alternative becomes Veggie scrambled eggs) is omitted from seeds
  until the event exists; add it to `db/seeds/development.rb` after writing the event (planned meal already shows it).

### Meal Served flow (custom; Plan: `meal_service`, `inventory_log.meal_service`)
The Plan's Add form for a meal service on the planned meal page is not generated (one-per-meal link); creation happens only through this flow.
On the dashboard each of today's meals has a Meal Served button (any staff member of the home). Screens:
`sketches/meal-served-diners.html` → `meal-served-confirm.html` → `meal-served-options.html` → `meal-usage-edit.html`; both Log Usage and Edit's
Log usage return to the dashboard, where the meal shows "Served ✓ <time> by <name>".
- Diners screen first: "Eating the main meal: <main recipe>" and "Eating the alternative: <alternative recipe>",
  both required whole numbers ≥ 0. Main is prefilled with the latest census count on or before today; alternative
  starts blank (hint "Census: 5 residents"), and staff lower main for anyone who took the alternative. The census
  only prefills; scaling uses the entered counts, stored on the meal service. Example: census 5, one resident took
  the alternative → staff enter 4 + 1.
  - Blank or negative values stay on the diners screen with an error on that field.
  - 0 + 0 is refused on the diners screen with "Enter at least one diner" (custom check; the Plan cannot state a sum).
  - Continue goes to the confirmation, which restates the counts: "Breakfast served to 4 (main) + 1 (alternative)?"
- Scaling: each ingredient = main recipe quantity × entered main diners ÷ servings + alternative recipe quantity ×
  entered alternative diners ÷ servings, summed by supply item, rounded to 2 decimals. Example: 3 main + 2 alternative
  at Monday breakfast → oats 1.5 × 3/6 = 0.75 lb, milk 0.5 × 3/6 = 0.25 gallon, eggs 1 × 2/6 = 0.33 dozen,
  vegetables 0.5 × 2/6 = 0.17 lb, cheddar 0.25 × 2/6 = 0.08 lb.
- Log Usage, in one transaction: creates the meal service (served by the signed-in person, served at now) and one
  Used inventory log per scaled item, each linked to the service and logged on today, and lowers each stock level's
  on hand. Example: Maple Monday breakfast with 4 + 1 entered logs Rolled oats 1 lb, Whole milk 0.33
  gallon, Large eggs 0.17 dozen, Frozen mixed vegetables 0.08 lb, Cheddar cheese 0.04 lb; oats on hand 3 → 2.
- Edit lists the same rows with quantity inputs, Remove buttons, and an Add ingredient row (any supply item in the
  Owner's catalog). Logging creates exactly the rows shown: change oats to 1.5, remove cheddar, add 1 box of waffles →
  logs oats 1.5, milk 0.33, eggs 0.17, vegetables 0.08, waffles 1, and no cheddar.
- Cancel at any step (diners, confirmation, pop-up, Edit) changes nothing: no service, no logs, no on-hand change.
- A second Meal Served on the same planned meal is refused (one service per meal); the dashboard shows the served state.
- A quantity larger than on hand: in Edit, the error shows on that row and nothing is saved; with one-click Log Usage
  the whole service is refused and the message suggests Edit. Items with no stock level at the home count as on hand 0.
- The seeded service is Maple's Monday lunch (served 12:05 by Carlos, 4 + 1 diners) with five Used logs (rice 1,
  black beans 1.33, cheddar 0.26, pasta 0.13, milk 0.03). Seeded on-hand values are not reduced by these logs.
- Deleting a meal service (Owner only) is blocked while usage logs point to it; the Owner deletes or keeps the logs first.

### Inventory grouped by storage type, Log usage / Log received, and on-hand updates
- Inventory page groups a home's stock levels by the supply item's storage type, with Log usage and Log received on
  each row that open the log form with the item and kind prefilled.
- Saving a log updates the matching stock level's on hand in the same transaction: Used subtracts, Received adds.
  Examples: Maple Whole milk on hand 1, log Received 2 → 3; log Used 1.5 lb oats at 3 → 1.5. A Used quantity larger than
  on hand is refused with an error (open question: or clamp at 0). Editing or deleting a log (Owner only) reverses
  and reapplies its effect. Logging an item with no stock level at that home creates one with default rules.
- Add item / Remove (generated for the House Manager and Owner): Add picks a supply item from the Owner's catalog and
  an on-hand count; ordering rules keep their defaults until the Owner edits them (update stays Owner-only, since one
  update Policy cannot split fields). Remove deletes the stock level only; that item's logs stay. New catalog items
  remain Owner-only. Example: Marcus adds Frozen whole grain waffles with on hand 0 at Maple; Carlos sees no
  Add or Remove.

### Shopping list generation and pack optimizer
"Generate" on a home's shopping list for week W (House Manager or Owner) fills draft lines:
1. Diners, per meal slot (day of week + meal): R = latest census on or before W's Monday. Planned alternative
   diners A = the average alternative count entered by Meal Served for that same slot at that home over the last
   4 weeks before generation, rounded up; with no history, A = 1 (a default the owner can change later). Main
   diners = R − A (not below 0). Computed at generation time, not stored.
2. For each planned meal in W: each ingredient of the main recipe × main diners ÷ servings, and of the alternative
   recipe × A ÷ servings. Sum by supply item across all recipes (consolidation).
3. Add each stock level's expected weekly usage (meant for household items; any item with it set) to its need.
   Shortfall = need + buffer − on hand. Order only when shortfall > 0.
4. Packs = the fewest whole packs whose total (packs × pack size) covers the shortfall and is at least the minimum
   order quantity; order quantity = packs × pack size. Items without a stock level at the home use on hand 0, buffer 0,
   pack size 1.
Acceptance examples (Maple, week of Dec 7, census 5, generated before Dec 7; the seeded Monday lunch service falls
inside week W, so no slot has history and every slot plans 1 alternative, 4 main):
- Frozen ground turkey: need 1 lb (Monday dinner mild chili 2 lb × 4/8), on hand 1, buffer 2 → shortfall 2; pack 1 lb,
  minimum 2 → 2 packs, order 2 lb.
- Whole milk: need 0.6 gallon (oats 0.5 × 5/6 + pasta bake 0.25 × 6/8), on hand 1, buffer 1 → 1 pack, order 1 gallon.
- Frozen mixed vegetables: need 1.25 lb, on hand 2, buffer 1 → shortfall 0.25; pack 2 lb → 1 pack, order 2 lb.
- Large eggs: need 1 dozen, on hand 2, buffer 1 → shortfall 0 → no line.
- Laundry detergent (in no recipe, expected weekly usage 0.5): need 0.5, on hand 1, buffer 1 → shortfall 0.5 → 1 bottle.
  Paper towels (weekly 6): need 6, on hand 8, buffer 6 → shortfall 4; pack 12 → 1 pack, order 12 rolls.
  (The seeded draft predates these rules and does not include them; regenerate to add them.)
- History: if Monday lunch's last four services recorded 1, 2, 0, and 2 alternative diners, the average 1.25 rounds
  up to 2, so Monday lunch plans 2 alternative and 3 main; a slot with services in only two of those weeks averages
  those two.
- Regenerating replaces a draft's lines; an approved list cannot be regenerated.
- The seeded draft list shows the first three lines above.

### Orders: approval creates an order (Plan: `owner` transition `shopping_list.status.approve`, `purchase_order`)
- Approving a draft shopping list (House Manager or Owner) also creates that home's pending Order for the list, in
  one transaction. Example: approving Maple's Dec 7 list creates a Pending order listed first on Orders; approving
  twice is impossible (the list is no longer Draft, and one order per list).
- Order Placed (generated button, House Manager or Owner) moves Pending → Placed and stamps placed_at. Marcus can place
  Maple orders but not Birch orders (he is a caregiver there).
- Until the approve event is written, approved lists and their orders are left out of the seeds (Maple Nov 30 received
  order, Birch Dec 7 partially received order, Maple Nov 23 cancelled order). The Nov 28 eggs and Dec 2 rice receipt
  logs seed without their order links. Add them to `db/seeds/development.rb` after writing the event.
- Order states: Pending → Placed → Partially received → Received, or Cancelled from Pending, Placed, or Partially
  received. Each shopping-list line tracks `received_quantity` (default 0); a line is pending while it is below the
  order quantity.

### Order Received flow (custom; Plan: `purchase_order.status.receive`, `inventory_log.purchase_order`)
Order Received on a Placed or Partially received order (any staff member of the home) opens
`sketches/order-receive-confirm.html`: "Log receipt of Order for week of Dec 7 — 1 remaining item?" with Log Receipt,
Edit, and Cancel. The generated receive button's authorization stays; the custom flow wraps it.
- Log Receipt, in one transaction: one Received inventory log per still-pending line for its remaining quantity
  (order quantity − received quantity; logged by the signed-in person, today, linked to the order), raises on hand,
  sets each line's received quantity to its order quantity, and fires `receive!` (received_at). Example: Birch Dec 7
  order, rice already received → logs only dish soap 2 (on hand 0 → 2); the order becomes Received.
- Edit (`sketches/order-receive-edit.html`): the remaining rows with quantity, optional cost per row, Remove, and Add
  item (any catalog item). Logging creates exactly the rows shown (dish soap changed to 1, paper towels 12 added at
  $9.99 → logs dish soap 1 and paper towels 12) and marks the order Received.
- Cancel at any step changes nothing. A Received or Cancelled order cannot be received again (button gone; a repeated
  request is refused). An item with no stock level at the home gets one created with default rules.

### Split Receipt flow (custom; Plan: `purchase_order.status.receive_part`, `shopping_list_line.received_quantity`)
On a Placed or Partially received order, Split Receipt (any staff member of the home) opens
`sketches/order-split-receipt.html`: a checklist of the still-pending lines, each with a checkbox, a quantity defaulting
to the remaining amount (editable), and an optional cost; then Log Receipt.
- At least one item must be checked; otherwise the checklist shows "Check at least one item" and nothing is saved.
- In one transaction: one Received log per checked item (linked to the order), on hand raised, received quantity
  increased by the logged amount; unchecked items stay pending. If no line remains pending the order fires
  `receive!` (Received), otherwise `receive_part!` (Partially received).
- Examples, Birch Dec 7 order (dish soap 2, rice 10, placed): check rice 10 only → rice log 10, rice on hand 5 → 15,
  order Partially received ("1 of 2 items received"). Then check dish soap with quantity 1 → order stays Partially
  received with 1 bottle pending; then Order Received logs the last 1 and the order is Received.
- Over-delivery is accepted (owner decision): a quantity above the remaining amount is logged in full, received
  quantity may exceed the order quantity, and that line counts as received (not pending). Example: rice ordered 10,
  12 arrive → log 12, on hand 5 → 17, received quantity 12, line shows "12 of 10 received (+2 extra)". The same holds
  for Order Received's Edit screen. Received quantity still can't be negative.

### Cancel order (custom form; Plan: `purchase_order.status.cancel`, `purchase_order.cancel_reason`)
House Manager or Owner, from Pending, Placed, or Partially received. The custom Cancel order form
(`sketches/order-cancel.html`) has a required reason textarea and saves the reason and fires `cancel!` (cancelled_at)
in one step. The Plan also offers the reason on the order's generated Edit page, and requires it once the order is
Cancelled, following the state-machine guidance that a button collects nothing; the custom form replaces that
two-step path.
- A blank reason keeps the order open with an error on the reason.
- Cancelling a Partially received order cancels only the still-pending lines; received logs and quantities stay.
  Example: Birch Dec 7 with rice received → cancelled with reason "Dish soap is back-ordered; buying it locally
  this week."; the rice log remains and rice on hand is unchanged.
- Cancelled orders show the reason on the order page and the Orders list (Maple Nov 23: "Supplier closed for the
  holiday; bought locally instead."). A Cancelled order cannot be placed, received, or cancelled again.

### Recipe import from a link (custom pages, `sketches/recipe-import.html` → `recipe-import-review.html`)
Cooks, House Managers, and the Owner paste a URL; the server fetches it, reads schema.org `Recipe` JSON-LD
(name, recipeYield → servings, recipeInstructions, recipeIngredient), and shows a review form. Each ingredient line is
matched to a supply item by name. The Review imported recipe form edits everything before saving: name, servings,
meal type, instructions, and ingredient rows (quantity, unit, supply item select), with Add and Remove rows; unmatched
lines are flagged and must be matched or removed. Nothing is saved until Save, which creates one Recipe with
`source_url` and its ingredients (a home version when started from a home).
- A page with valid JSON-LD prefills "Easy turkey chili", servings 8; changing servings to 6 and removing chili powder
  saves servings 6 with three ingredients.
- Save with an unmatched line shows an error on that row and saves nothing. Back or leaving the page saves nothing.
- A page with no Recipe data shows "No recipe found at that link" and saves nothing; fetches are limited to http/https
  with a timeout and size limit.

### Reports (custom page, `sketches/reports.html`)
Purchases (Received logs with cost) and usage (Used logs) over a chosen date range, grouped by item, storage type, and
home, with total spend. Owner sees all their homes; staff see only their homes. Example, November 2026: spend $13.92
(Refrigerated $7.98, Pantry $5.94); usage Maple turkey 2 lb, oats 1.5 lb; Birch dish soap 1 bottle.

Expected vs actual usage (section on the Reports page): a search box filters items by name (case-insensitive,
partial), a week selector picks a Monday-start week, and a table shows item | storage type | expected | actual |
difference for one home, highlighting actual more than 15% over expected.
- Expected, food items: for served meals, recipe needs scaled by the entered diners (main × main diners ÷ servings +
  alternative × alternative diners ÷ servings); for planned meals not yet served, the same with planned diners
  (census minus the slot's recent average of alternative diners, rounded up; 1 with no history), as in shopping
  list generation. Household items (and any item with it set): the stock level's
  expected weekly usage.
- Actual: sum of Used logs for that item, home, and week.
- Examples, Maple week of Dec 7 (in progress): Long-grain rice expected 1, actual 1 (served lunch), difference 0;
  Laundry detergent expected 0.5, actual 1 → +0.5, 100% over, highlighted; searching "milk" shows only Whole milk
  (expected 0.6, actual 0.03). An item with expected 0 and some actual usage is highlighted.

### Ordering rules page (Owner)
One editable table of a home's stock levels (buffer, pack size, minimum order, expected weekly usage). The Plan
already restricts these edits to the Owner.

### Staff without invitations
The Plan has no invitations: staff sign up themselves, then the Owner adds them on the home's page by exact email and
picks a role (the form reveals whether an email has an account). If the owner wants invitations later, build them
here.

## Feasibility findings and open questions

- Menu cycle rotation: which date starts the cycle and how many weeks it has (cycle length = number of standard weeks?).
  Assumed: the House Manager or Owner picks the standard week when creating a home's weekly menu.
- Who creates a home's weekly menu: assumed House Manager or Owner (same people who approve changes).
- Quantity scaling: assumed proportional (diners ÷ servings); alternative is rounding up to whole batches.
- Unit conversions: assumed ingredient quantities are in the supply item's counting unit; no conversion.
- Used more than on hand: refuse or clamp at 0?
- Default of 1 planned alternative diner when a meal slot has no history (owner may change it later).
- Meal Served: today only, in America/New_York (owner decision, batch 4). Open: whether rounding to 2 decimals suits
  counting units like dozen.
- Time zone: America/New_York (owner decision, batch 4).
- Purchase orders: should the generated `receive_part` and `cancel` actions be removed or redirected to Split Receipt /
  Cancel order? `receive_part`'s generated example asserts its bare behavior.
- Split receipt: a delivery larger than the remaining amount is accepted (owner decision, written in batch 3).
- Shopping list: should an item below its buffer that this week's menu does not use (and that has no expected weekly
  usage) be added to the list to restock it? Currently not.
- Order receipt: should Order Received refuse logging with every row removed, instead of marking the order Received
  with nothing logged?
- Expected weekly usage for food items: also added to shopping lists when set (assumed yes).
- Should shopping-list lines be editable only while the list is Draft? (Plan allows House Manager/Owner edits any time.)
- Deleting an Account is not offered; References to people use restrict.
- Schema.org import works only for sites that publish JSON-LD; others need manual entry.

## After Compile

- [ ] Error tracking: set `ROLLBAR_ACCESS_TOKEN` in the Render environment to report production errors.
- [ ] Performance monitoring: set `SKYLIGHT_AUTHENTICATION` in the Render environment to turn on Skylight.
- [ ] Email: password reset and unlock mail go through Resend. Until the owner sets `RESEND_API_KEY` in Render, a
      password reset shows the error page; until a sending domain is verified, no one else receives mail. Sign-up and
      sign-in work before then. Follow "Mail through Resend" in `DEPLOY.md`, including `MAIL_FROM`, before real users.
- [ ] Deploy: create a separate Render Hobby workspace for this app (never Pro or a paid plan; if Hobby shows "Limit
      reached", use the existing Hobby workspace with the fewest free services and tell the owner the 750 free hours
      are shared). Follow the Blueprint path in `DEPLOY.md`. The free plan sleeps when idle.
- [ ] After the first successful production deploy, ask: "Would you like me to check this app regularly for production
      problems and propose fixes in pull requests?" Record the answer here; only on opt-in set up `maintain-app`.
- The owner sets every key; never ask for, print, or commit a value.

## Selected screens

- Review: `01a23314-a170-7ac1-ac27-70d6f1b60c3d` · Plan source SHA-256: `d306b19cc1de397d247edc765c97147af0684355db39c76f2ffe6f788368bca4` · analysis: valid (graph version 7; 32 gaps, 3 warnings), GapSet SHA-256: `c25e1b8ca7bd88a0db38c62fa25638ec11c61cc2a765d87ce40ba0395afffece`.
- Generated vs custom: each screen's top strip says "Standard generated page" or "Custom page".

| File | SHA-256 |
| --- | --- |
| `sketches/BASECOAT-LICENSE.md` | `160a6cea26ff1931297957499ab739e94c4bc79ecea18b490c9f533fa76ace78` |
| `sketches/basecoat-vega.cdn.min.css` | `f211c0307209dc08d91c575eaf67fe22304ad7f607f54cb23223e045fc1635cd` |
| `sketches/board.json` | `6342a4be47ca1e3d7db3920034199ed09f63e663cfe69351700dd7b399c166ad` |
| `sketches/census.html` | `94740bd929f0e7754e4316228d7d370da1d9f3c6166f1343ab363baed1f7763e` |
| `sketches/change-request.html` | `fde8fc3b6146428b64157e6d443e5184e7ee6491321ec477d1f25a6d564ee9a1` |
| `sketches/home.html` | `64b90407c1fd20e0826589e5960810003a257cbba865c1a2fe7d6db8b4114999` |
| `sketches/inventory.html` | `595cca7c5280918fbcc7a9add2156aa38b6120daf9996aa0db6343140d9666b9` |
| `sketches/log-entry.html` | `97a5f27e98c3672e06803da201fa4c865b0d86deac04fef5730d861814de467f` |
| `sketches/meal-served-confirm.html` | `acb244f3502f626b288d06c70f81826f1015b3386cb5de5bed6ccf90cc4f566e` |
| `sketches/meal-served-diners.html` | `cce6ec61feb14f125e0df4fe25ceaf080748a7c727cd2121a29235072d12b01e` |
| `sketches/meal-served-options.html` | `bf25ae5891827eedd123f6d071cbb679c02154225750f6374347e31068592ba7` |
| `sketches/meal-usage-edit.html` | `b06ce5090386cb99fd816fab35abbfc071543d3b8199562b5d8d74d8b210e73d` |
| `sketches/order-cancel.html` | `36da65b1d8fa15ddcb74d12bd09f6184db8f7bd9b2d757267aecce57cd9b95f0` |
| `sketches/order-receive-confirm.html` | `627e688cee60f5df56fdfc6c42f4c766d9422dcfa4b603c27164a4b942a1e85c` |
| `sketches/order-receive-edit.html` | `bd1563640213031eaf70f8054d179ae984ebceba99d2fd5f921d80acc33e1821` |
| `sketches/order-split-receipt.html` | `0c12cb5f43a093d3090747efef085d49733b87372ff50ebaca4dd8334d01018e` |
| `sketches/ordering-rules.html` | `31b513734ab6ad269d532888380426f7b30e5c4fb7370e352b214b0c3864383b` |
| `sketches/orders.html` | `4f4fa0c86406be0f24486ffa83307f554b09c225c7051eb3d26ed9ab1592ee40` |
| `sketches/print-menu.html` | `463dd73db1d0236845c97ed0427f623c9365ca84e311398721489866e8e448e3` |
| `sketches/recipe-import-review.html` | `5355e51e5f0dec47a1572133d328d0dc154c5b409475be13a87aa8837d67dc6e` |
| `sketches/recipe-import.html` | `96344993865d7cd018eae0419040682b6452bf6fc8c02eb32795c9a4f8cb88f6` |
| `sketches/recipe.html` | `20b93a11a920772ba1238ee03c4232548ce8159fe12c7744795f3f2b09ac510f` |
| `sketches/reports.html` | `292ee92f28246cf6a234c60afa7507102f0fe3a68a3c03034897df1dfa7f1ec6` |
| `sketches/screens.css` | `64705c605b0e356c9342ebd1bcd40a8f370e83c624cc0d93467018b755f94469` |
| `sketches/shopping-list.html` | `81526f9e0f99d17b1d49fd7c846db0df91ed2032039a3ba75e0e1b3904dceca2` |
| `sketches/staff.html` | `e85ba05d68ebbe3a85bdb90cfb95bd1ac063892f9b90c8a792eafde310a5cf42` |
| `sketches/weekly-menu.html` | `dfc1e49f38620abc182c8a4a6f52dfc9181fceafc8d88b3b5b48436b45c1c975` |
