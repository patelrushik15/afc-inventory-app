# Pantry Ledger

Pantry Ledger helps adult foster care homes run their kitchens and supply closets: food (pantry, refrigerated,
frozen) and household supplies, never medications. An Owner runs several homes and keeps a shared library of supply
items, recipes, and a standard menu cycle where every meal has a main and an alternative. Staff join homes with a
per-home role (Caregiver, Cook, House Manager). They log usage, meals served, and deliveries; request menu changes
with a reason for a House Manager or the Owner to approve; record the head-count census; and work from shopping lists
generated from next week's menu and census, which become orders that are placed, received (in parts if needed), or
cancelled with a reason. Reports compare purchases and expected vs. actual usage. This generated starting point covers
the records, pages, access rules, and workflow buttons; the custom flows (Meal Served, order receipt, list generation
and the pack optimizer, recipe import, reports) are listed in `.firstdraft/design/implementation-notes.md` and under
Behavior to write below.

## Setup and run

Use the Ruby and Node versions in [`.ruby-version`](.ruby-version) and [`.node-version`](.node-version),
and PostgreSQL 18 (the schema uses `uuidv7()`). The [Dev Container](.devcontainer/devcontainer.json) supplies these
and a browser for system specs. Open the repository in that container, or install the toolchain locally, then run:

```sh
bin/setup --skip-server
npm run build
npm run build:css
bundle exec rspec
bin/dev
```

Setup installs Ruby and JavaScript dependencies and prepares the database. Without `--skip-server`, it also
starts `bin/dev`. Build the assets and run the specs before the first preview; [Checks](#checks) covers both.
The specs that [Behavior to write](#behavior-to-write) names fail, and the pages it names deny or raise, until you
write that behavior. Write all of it before the first preview, in the order [AGENTS.md](AGENTS.md) gives.
The development process runs Rails and the JavaScript/CSS watchers; open
[localhost:3000](http://localhost:3000), or the forwarded application port in a Codespace.

### Local configuration

No `.env` file is required for ordinary setup. For overrides, copy [`.env.example`](.env.example) to a gitignored
`.env` or `.env.development.local`. Dotenv loads local overrides before shared files; existing process environment
values win, and tests ignore `.env.local`. Never commit secrets.

`bin/lint-env` checks env-file key names without printing values. Missing optional files are fine; unknown keys
make a direct invocation fail, while setup warns and continues. Explicit paths must exist. This checks names,
not credentials or service connectivity; features validate their configuration when used.

### Mail

Production sends mail through Resend's HTTP API; development and test keep Action Mailer's defaults, and tests
collect messages in `ActionMailer::Base.deliveries`. `ApplicationMailer` sends from `MAIL_FROM`. Until it is set,
mail comes from Resend's test sender, which delivers only to the address that owns the Resend account. Production needs `RESEND_API_KEY`; without it, the first message
raises a `KeyError` naming it. Send mail inside the request with `deliver_now`: production's in-process job queue loses a
`deliver_later` message on restart, deploy, or sleep. [DEPLOY.md](DEPLOY.md#mail-through-resend) covers the key,
the sending domain, and Resend's quotas.

### Development samples

Setup loads the disposable records in [`db/seeds/development.rb`](db/seeds/development.rb) when it initializes
the development database. To load them into an already prepared development database, run:

```sh
RAILS_ENV=development bin/rails db:seed
```

Keep these samples in the development seed file; ordinary production seeding does not load them.
Ordinary samples match their generated attribute values. If you edit those values, rerunning seeds can recreate
the original sample instead of updating your edited record.

After setup and starting the app, open `/login` on your private development preview and use an initial demo login:

- Email: `dana@example.com`; initial password: `a development passphrase`.

- Email: `carlos@example.com`; initial password: `a development passphrase`.

- Email: `priya@example.com`; initial password: `a development passphrase`.

- Email: `marcus@example.com`; initial password: `a development passphrase`.

These deliberately public credentials are for disposable local development Accounts only. Never reuse a real
password. Demo Accounts match by email; reseeding reapplies their mutable sample values. Seeding preserves an
existing password, so after changing it, sign in with your chosen password instead of the initial value above.
Demo Accounts are created only in development; they are not production credentials.

### Development container and Codespaces

PostgreSQL data persists across container recreation in the named volume mounted at `/var/lib/postgresql`.
Keep that PostgreSQL 18 volume root; the older `/var/lib/postgresql/data` mount is incompatible. Compose waits for
Selenium's health check before starting Rails. Run system specs serially with the configured fixed Capybara
server port.

Keep a Codespaces development port private: development includes detailed errors and web-console.
Rails admits the exact forwarded host built from the Codespace name, `PORT`, and the forwarding domain; it does not
admit sibling Codespaces. Set `PORT` when changing the application port; `rails server -p` alone does not change
that host rule. Codespaces development disables the additional CSRF Origin-header check while retaining
form-authenticity-token verification. Other development environments and production retain Rails' default Origin
validation. Action Cable's localhost-only development origins are separate: add the exact Codespaces origin if
you need to preview broadcasts there. These settings do not establish production domain policy.

The container's SSH service accepts public-key authentication for `vscode`; root/password logins and non-loopback
remote forwards are disabled. Port 2222 is not forwarded by this configuration.

Before resetting an existing volume, back up data that matters. For disposable data only, find this checkout's
exact project with `docker compose ls --all`, then run from the repository root:

```sh
docker compose --project-name PROJECT_NAME --file .devcontainer/compose.yaml down --volumes
```

Replace `PROJECT_NAME` with that exact name. This removes its containers and declared volumes; the next start
initializes a fresh database. Do not prune unrelated Docker volumes.

## Checks

After setup, build assets before running specs in a fresh checkout:

```sh
npm run build
npm run build:css
bundle exec rspec
```

Run `bundle exec rspec spec/system` for browser specs, or pass a specific spec path for a focused check. Local
system specs need Chrome; the Dev Container uses its healthy Selenium service. System visits and clicks include
accessibility checks. Native browser simulation stays upstream in Core; configure a driver when adding an
application-specific native browser scenario. Simulated user-agent checks do not establish actual device behavior.

```sh
bundle exec standardrb
bundle exec erb_lint --lint-all
npm run check
bin/ci
```

`bin/ci` builds assets and runs application tests, lint, and audits with working edits. `config/ci.rb` sorts its
steps into four groups, run in order: `setup`; `checks`, the audits, linters, `active_record_doctor`, and asset
builds; `specs`, RSpec without system specs plus a seed replant; and `system`. `bin/ci checks` runs one group, and
`bundle exec rspec --only-failures` reruns only the examples that failed last. GitHub Actions runs each group as its
own step, then runs `git diff --exit-code`, even when a group failed, to detect tracked changes produced by setup and
verification in a clean checkout.
Until you write the behavior under [Behavior to write](#behavior-to-write), the Tests: RSpec step, in
the `specs` group, fails through it, and so does the Tests: System step, in the `system` group, when a system spec
visits a page that calls an unwritten scope or Policy; every other step should pass.
Before changes that affect production delivery, also run `bin/production-smoke`. It requires Docker, builds the
application's image, runs its normal entrypoint with a fresh PostgreSQL database, checks applied migrations and `/up`
and `/ready`, and requires a non-root runtime user. It follows the application's declared configuration and requests
no other path. By default it builds its own image and removes it afterwards; with `PRODUCTION_SMOKE_IMAGE` set, it
tests that image instead and keeps it. In GitHub Actions, the `production-smoke` job builds the image first, with a
layer cache that only pushes to `main` write, so a pull request reads the cache and never writes it. The job then
hands that image to the script through `PRODUCTION_SMOKE_IMAGE`. Cover your application's jobs and channels in its own
tests. Core's package, security-header, and synthetic adapter and concurrency checks run upstream. After changing
development-container configuration or dependencies, rebuild it and run setup and tests inside it. Application CI does
not automatically test that environment on every pull request; add dedicated coverage if needed. These local checks do
not prove a hosted deployment or a fresh Codespace attachment.

The shared dotenv parser, synthetic setup failure cases, and Codespaces host/CSRF configuration are qualified
upstream in Core. Application CI runs its actual setup; add focused tests when application-specific script or
development-configuration changes warrant them.

Synthetic UI fixtures and accessibility-retry message checks also stay upstream. View specs cover flash and
forbidden-page rendering; actual application journeys should cover visible feedback and interaction behavior.

Use minimal FactoryBot factories in `spec/factories`, with scenario values and relationships visible in the spec.
Use `build` when persistence is unnecessary; keep request payloads and authentication setup explicit. WebMock
blocks external HTTP in specs. Bullet catches exercised association N+1 paths; use `n_plus_one_control` query-growth
specs for important collections and explicit-query loops. Set up fixtures before measurement. For a direct model
example, use `Bullet.profile` around the behavior; request/system collection is automatic. Unused-preload and
counter-cache advice remains advisory in development.

When changing relationships or deletion rules, check which related records are deleted, retained, or detached.
Use concrete model or workflow examples; the starting specs do not cover future tables automatically.

### Background job transactions

`ApplicationJob` deliberately defers enqueueing until the surrounding Active Record transaction commits and
discards work when it rolls back. This keeps workers from racing uncommitted records or receiving work for
rolled-back changes. Its two transaction specs protect the application's choice; Rails tests the mechanism.
Change the specs alongside an intentional change to that policy.

The production queue runs jobs in-process on threads, so without after-commit enqueueing a job could start before
its records are visible. Explicit after-commit enqueueing keeps the selected timing independent of the queue
backend. A queue failure or restart after commit cannot roll back the committed application transaction; this is
not atomic delivery, and a queued job is lost when the web service restarts, deploys, or sleeps. Move to a durable
queue before relying on a job; [DEPLOY.md](DEPLOY.md#health-sleeping-and-background-work) describes the tradeoff. See
[Rails transaction guidance](https://guides.rubyonrails.org/active_job_basics.html#transactional-integrity-on-jobs).

### Event buttons

A details page's event button submits to its own controller action. The action asks the page's checks and the
event's Policy of the record as it loaded it, then fires the event, whose bang method locks and reloads the row. Of
two requests that loaded one state, the second is refused when the event cannot leave the new state. The lock
covers the state, not the check: a change to who owns the record, or to anything else the Policy reads, that
commits between the check and the event is not seen, and the event still fires. Where that matters, take the lock
before the check, for example with `with_lock`.

## Continue development

Every file is ordinary application source. Extend or replace it directly with Rails and established libraries.
Read [UI.md](UI.md) for component and interaction conventions and its [Assets guide](UI.md#assets) for the build
pipeline and adding a previously unused picker. Read [AGENTS.md](AGENTS.md) for agent guidance and
[DEPLOY.md](DEPLOY.md) for deployment, email, domain policy, and the policy drafts to complete before launch.
Retain the [MIT notice](licenses/first-draft-MIT.txt) for the starter code and the required third-party notices
under [licenses](licenses).

Rails model/scaffold generators use RSpec and FactoryBot. Complete their pending request examples and meaningful
factory relationships when adding behavior; generated empty attributes are not an application scenario.

Application table generators default to UUID primary/reference keys and PostgreSQL 18's `uuidv7()` primary-key
default. An explicit `--primary-key-type=bigint` keeps Rails' bigint output, including references; choose each
reference type to match its target when mixing key types. Existing tables retain their types/defaults. Framework
migrations have their own templates: Active Storage, Action Text, and Action Mailbox may use the generator key type
but retain `gen_random_uuid()` for UUID defaults. Check unrun framework migrations when changing this setting.

If retained, `.firstdraft/submitted-foundation-plan.json` and `.firstdraft/gaps.json` record the compiled Plan and its
reviewed support gaps, and `.firstdraft/design/implementation-notes.md` may contain product decisions and open
questions. Read them before feature work. The Plan and gaps are never updated; where the code disagrees with them,
the code wins. The `.firstdraft/` directory is removable context; setup, runtime, preview, and tests do not require
it. Inspect the actual application before claiming a feature is complete or choosing a second implementation.
This README lists every gap in `.firstdraft/gaps.json`, so nothing First Draft left out is recorded only there.
Each is under [Behavior to write](#behavior-to-write).

## Behavior to write

First Draft did not write the behavior below, or wrote only part of it. Where an item names a spec, that spec fails
until you write the item, and where First Draft could not derive an item's example, the spec holds a placeholder
example that raises `NotImplementedError` and says what the real example should check. While any of those specs fail,
`bin/ci` fails, and so does the CI workflow of a repository published to GitHub. Once the Render service exists,
Render deploys a pushed commit automatically only after its checks pass, so no later push goes live while they fail. A
changed service setting in `render.yaml` still syncs, as [Code deploys and Blueprint
sync](DEPLOY.md#code-deploys-and-blueprint-sync) explains. Creating the service deploys `main`'s newest commit, and a
failed check did not hold that deploy back when it was tested, so check that commit first, as [First
deploy](DEPLOY.md#first-deploy) says. An item that names no spec has none yet, so add one as you write it. Before the
first preview, write every item and replace every placeholder example with a real one. Delete an entry once its specs
pass; when none remain, delete this section and the sentences that link to it. [AGENTS.md](AGENTS.md) gives the order
of work, says what to do when you think an entry should change or go, and says how to treat any other failure and when
a spec may change.

### Pages and actions

First Draft did not generate the items below, or generated only part of each, and no spec covers them yet. Each
entry names the file where the item belongs and its place in the Plan, and says what is missing.

- **`home.low_stock_levels`** (`app/controllers/homes_controller.rb`) at `/application/entities/1/scaffold/show/projection/3` in `.firstdraft/submitted-foundation-plan.json`: The selected Association is not target-admitted here. This authored Scaffold meaning is omitted from generated Rails.

- **`planned_meal.meal_service.create_form`** (`app/controllers/planned_meals_controller.rb`) at `/application/entities/9/scaffold/show/projection/6/create_form` in `.firstdraft/submitted-foundation-plan.json`: Associated create requires an admitted direct collection Association. This authored Scaffold meaning is omitted from generated Rails.

- **`meal_service.scaffold.create`** (`app/controllers/meal_services_controller.rb`) at `/application/entities/10/scaffold/create` in `.firstdraft/submitted-foundation-plan.json`: The create definition has no selected route or associated-form consumer. This authored Scaffold meaning is omitted from generated Rails.

Each scope below raises `NotImplementedError` until you write it, so every page that calls it raises too and the
specs that request those pages fail. `NotImplementedError` is a `ScriptError`, not a `StandardError`, so
`rescue => error` does not catch it, and in production every request that reaches one answers 500.

- **`StockLevel.low_stock`** (`app/models/stock_level.rb`) returns the records that the Predicate `stock_level.low_stock` at `/application/entities/13/predicates/0` in `.firstdraft/submitted-foundation-plan.json` selects. No page calls it yet. `spec/models/stock_level_spec.rb` has a placeholder example for it.

No generated page, route, or action fires the events below, so a record changes state through one only when code
you add calls it. Some events belong to a button, with its route and controller action, and some to a job or another
caller. Each event's State Machine spec has a placeholder example that raises `NotImplementedError` until you write
a real example of what you add and delete the placeholder.

- **`MenuChangeRequest#approve!`** (`app/controllers/menu_change_requests_controller.rb`) moves `status` from `requested` to `approved`, as the transition `menu_change_request.status.approve` at `/application/entities/11/fields/1/settings/transitions/0` in `.firstdraft/submitted-foundation-plan.json` says, but no generated page, route, or action calls it. The event itself raises until you write it, as its entry under Rules says. The Plan says an Account that `menu_change_request.house_manager_decides` allows on the record may fire it, but First Draft generates a button only for an event it wrote. Add the code that calls it: a button with its route and controller action, or another caller such as a job. `spec/models/menu_change_request_state_machine_spec.rb` has a placeholder example for it.

- **`ShoppingList#approve!`** (`app/controllers/shopping_lists_controller.rb`) moves `status` from `draft` to `approved`, as the transition `shopping_list.status.approve` at `/application/entities/15/fields/1/settings/transitions/0` in `.firstdraft/submitted-foundation-plan.json` says, but no generated page, route, or action calls it. The event itself raises until you write it, as its entry under Rules says. The Plan says an Account that `shopping_list.house_manager_approves` allows on the record may fire it, but First Draft generates a button only for an event it wrote. Add the code that calls it: a button with its route and controller action, or another caller such as a job. `spec/models/shopping_list_state_machine_spec.rb` has a placeholder example for it.

### Rules

Each Validation below is declared with `validate` and an empty private method in its model, so records it should
reject still save. Rails calls the method on every validation, so it never raises. Add the error in that method, or
replace the declaration with the Rails validator that expresses the rule; its spec expects the error kind that
validator adds, such as `:taken` or `:greater_than`. A spec that names its Validation fails with an ordinary
expectation error until the rule is written; where First Draft could not build a record the rule rejects, that spec
is a placeholder.

- **`MenuChangeRequest#proposes_a_recipe`** (`app/models/menu_change_request.rb`) enforces the Validation `menu_change_request.proposes_a_recipe` at `/application/entities/11/validations/0` in `.firstdraft/submitted-foundation-plan.json`. Its `owner` description says what it enforces: A request proposes a main recipe, an alternative recipe, or both; with neither, add an error on the proposed main recipe. Until then the model accepts records it should reject. `spec/models/menu_change_request_spec.rb` has a placeholder example for it.

Each event below raises `NotImplementedError` until you write it, and so do its non-bang form and `may_` predicate.
A details page has a button only for an event First Draft wrote, so no generated page fires one of these, and only
its State Machine examples fail. Development seeds and spec setup never
fire one: a development record whose state needs one is left out of `db/seeds/development.rb`, and an example whose
setup needs one is listed under Test coverage to complete.

- **`MenuChangeRequest#approve!`** (`app/models/menu_change_request.rb`) moves `status` from `requested` to `approved` and sets `decided_at` to the current time, as the transition `menu_change_request.status.approve` at `/application/entities/11/fields/1/settings/transitions/0` in `.firstdraft/submitted-foundation-plan.json` says. Its `owner` description says the rest: Also apply the change to this home's planned meal only: replace its main recipe with the proposed main recipe and/or its alternative recipe with the proposed alternative recipe, in the same transaction. The standard menu cycle and other homes' weeks stay unchanged. Until then, `approve!`, `approve`, and `may_approve?` raise. Add `event :approve` to the `aasm :status` block and delete the three stub methods below it. `spec/models/menu_change_request_state_machine_spec.rb` covers it and has a placeholder example for the rest.

- **`ShoppingList#approve!`** (`app/models/shopping_list.rb`) moves `status` from `draft` to `approved` and sets `approved_at` to the current time, as the transition `shopping_list.status.approve` at `/application/entities/15/fields/1/settings/transitions/0` in `.firstdraft/submitted-foundation-plan.json` says. Its `owner` description says the rest: Also creates the home's pending order for this list, in the same transaction. Until then, `approve!`, `approve`, and `may_approve?` raise. Add `event :approve` to the `aasm :status` block and delete the three stub methods below it. `spec/models/shopping_list_state_machine_spec.rb` covers it and has a placeholder example for the rest.

### Data

First Draft did not generate the items below, or generated only part of each, and no spec covers them yet. Each
entry names the file where the item belongs and its place in the Plan, and says what is missing.

- **`menu_change_request.softer_tuesday`** (`db/seeds/development.rb`) at `/application/development_data/59` in `.firstdraft/submitted-foundation-plan.json`: Required Field menu_change_request.status has no target-compatible seed value. The generated development seed omits this record and dependent links.

- **`menu_change_request.softer_tuesday`** (`db/seeds/development.rb`) at `/application/development_data/59/fields/1/value` in `.firstdraft/submitted-foundation-plan.json`: Reaching the authored State Machine value fires menu_change_request.status.approve, which First Draft did not write. The generated development seed omits this Field value.

- **`shopping_list.maple_nov_30`** (`db/seeds/development.rb`) at `/application/development_data/88`, **`shopping_list.birch_dec_7`** (`db/seeds/development.rb`) at `/application/development_data/92`, and **`shopping_list.maple_nov_23`** (`db/seeds/development.rb`) at `/application/development_data/97` in `.firstdraft/submitted-foundation-plan.json`: Required Field shopping_list.status has no target-compatible seed value. The generated development seed omits this record and dependent links.

- **`shopping_list.maple_nov_30`** (`db/seeds/development.rb`) at `/application/development_data/88/fields/1/value`, **`shopping_list.birch_dec_7`** (`db/seeds/development.rb`) at `/application/development_data/92/fields/1/value`, and **`shopping_list.maple_nov_23`** (`db/seeds/development.rb`) at `/application/development_data/97/fields/1/value` in `.firstdraft/submitted-foundation-plan.json`: Reaching the authored State Machine value fires shopping_list.status.approve, which First Draft did not write. The generated development seed omits this Field value.

- **`shopping_list_line.nov_30_eggs`** (`db/seeds/development.rb`) at `/application/development_data/89`, **`shopping_list_line.birch_soap`** (`db/seeds/development.rb`) at `/application/development_data/93`, and **`shopping_list_line.birch_rice`** (`db/seeds/development.rb`) at `/application/development_data/94` in `.firstdraft/submitted-foundation-plan.json`: Required Reference shopping_list_line.shopping_list has no available seed target. The generated development seed omits this record and dependent links.

- **`shopping_list_line.nov_30_eggs`** (`db/seeds/development.rb`) at `/application/development_data/89/references/0/value`, **`purchase_order.maple_nov_30`** (`db/seeds/development.rb`) at `/application/development_data/90/references/1/value`, **`inventory_log.nov_30_eggs_received`** (`db/seeds/development.rb`) at `/application/development_data/91/references/3/value`, **`shopping_list_line.birch_soap`** (`db/seeds/development.rb`) at `/application/development_data/93/references/0/value`, **`shopping_list_line.birch_rice`** (`db/seeds/development.rb`) at `/application/development_data/94/references/0/value`, **`purchase_order.birch_dec_7`** (`db/seeds/development.rb`) at `/application/development_data/95/references/1/value`, **`inventory_log.birch_rice_received`** (`db/seeds/development.rb`) at `/application/development_data/96/references/3/value`, and **`purchase_order.maple_nov_23`** (`db/seeds/development.rb`) at `/application/development_data/98/references/1/value` in `.firstdraft/submitted-foundation-plan.json`: The referenced seeded record is omitted from generated seeds. The generated development seed omits this Reference value.

- **`purchase_order.maple_nov_30`** (`db/seeds/development.rb`) at `/application/development_data/90`, **`purchase_order.birch_dec_7`** (`db/seeds/development.rb`) at `/application/development_data/95`, and **`purchase_order.maple_nov_23`** (`db/seeds/development.rb`) at `/application/development_data/98` in `.firstdraft/submitted-foundation-plan.json`: Required Reference purchase_order.shopping_list has no available seed target. The generated development seed omits this record and dependent links.

- **`home.low_stock_levels`** (`app/models/home.rb`) at `/application/entities/1/associations/3` in `.firstdraft/submitted-foundation-plan.json`: A predicated Association requires an admitted Predicate scope on its result Entity. The Association declaration is omitted.

- **`inventory_log.cost`** (`app/models/inventory_log.rb`) at `/application/entities/14/fields/2` in `.firstdraft/submitted-foundation-plan.json`: The Field is stored as a decimal with two decimal places, but currency-aware arithmetic, allocation, and rounding are not generated. Amounts are entered, stored, and displayed; splitting, rounding, and currency handling remain work after compilation.

## Test coverage to complete

The following behaviors do not yet have runnable tests. Each entry describes the missing setup or implementation
work and the next step.

- **PurchaseOrder: cancel transitions status from partially_received** (`spec/models/purchase_order_state_machine_spec.rb`): status locks and reloads its record before an event fires, so the values that cancelled needs must be saved while status is partially_received, and setup cannot show that partially_received accepts them. Save the values the cancelled status needs on a partially_received record, then test cancel from partially_received.

- **PurchaseOrder: cancel transitions status from pending** (`spec/models/purchase_order_state_machine_spec.rb`): status locks and reloads its record before an event fires, so the values that cancelled needs must be saved while status is pending, and setup cannot show that pending accepts them. Save the values the cancelled status needs on a pending record, then test cancel from pending.

- **PurchaseOrder: cancel transitions status from placed** (`spec/models/purchase_order_state_machine_spec.rb`): status locks and reloads its record before an event fires, so the values that cancelled needs must be saved while status is placed, and setup cannot show that placed accepts them. Save the values the cancelled status needs on a placed record, then test cancel from placed.

- **StandardMeal: manage allows the authorized account and denies other accounts** (`spec/policies/standard_meal_policy_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create a record satisfying this Policy and two accounts, then check the allowed and denied results.

- **StandardMeal: manage shows only records visible to the account** (`spec/policies/standard_meal_policy_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create records visible to two different accounts, then check that each account sees only its records.

- **StandardWeek: manage allows the authorized account and denies other accounts** (`spec/policies/standard_week_policy_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create a record satisfying this Policy and two accounts, then check the allowed and denied results.

- **StandardWeek: manage shows only records visible to the account** (`spec/policies/standard_week_policy_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create records visible to two different accounts, then check that each account sees only its records.

- **SupplyItem: manage allows the authorized account and denies other accounts** (`spec/policies/supply_item_policy_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create a record satisfying this Policy and two accounts, then check the allowed and denied results.

- **SupplyItem: manage shows only records visible to the account** (`spec/policies/supply_item_policy_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create records visible to two different accounts, then check that each account sees only its records.

- **CensusEntry: update redirects to a page that loads** (`spec/requests/census_entries_spec.rb`): update redirects to the CensusEntry show page, which checks census_entry.read_with_home while the update checks census_entry.house_manager_records, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and census_entry.read_with_home denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **Home census: create persists the submitted values** (`spec/requests/homes/census_entries_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home census: create prevents another account from accessing protected records** (`spec/requests/homes/census_entries_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home census: create rejects a missing effective_on without persisting changes** (`spec/requests/homes/census_entries_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home census: index lists accessible records** (`spec/requests/homes/census_entries_spec.rb`): census_entry.read_with_home needs explicit setup for a CensusEntry on the Home page. Create a Home that this account may read, with a CensusEntry that census_entry.read_with_home admits for this account, then check that the collection page and the Home page list it.

- **Home census: new accepts a permitted new-record request** (`spec/requests/homes/census_entries_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home census: new prevents another account from accessing protected records** (`spec/requests/homes/census_entries_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home usage and receipts: create persists the submitted values** (`spec/requests/homes/inventory_logs_spec.rb`): this write needs input satisfying inventory_log.cost.only_for_receipts and its condition. Create qualifying records and request values, then add this request example.

- **Home usage and receipts: create prevents a guest from accessing protected records** (`spec/requests/homes/inventory_logs_spec.rb`): this write needs input satisfying inventory_log.cost.only_for_receipts and its condition. Create qualifying records and request values, then add this request example.

- **Home usage and receipts: create prevents another account from accessing protected records** (`spec/requests/homes/inventory_logs_spec.rb`): this write needs input satisfying inventory_log.cost.only_for_receipts and its condition. Create qualifying records and request values, then add this request example.

- **Home usage and receipts: create rejects a missing supply_item without persisting changes** (`spec/requests/homes/inventory_logs_spec.rb`): this write needs input satisfying inventory_log.cost.only_for_receipts and its condition. Create qualifying records and request values, then add this request example.

- **Home usage and receipts: index lists accessible records** (`spec/requests/homes/inventory_logs_spec.rb`): inventory_log.read_with_home needs explicit setup for a InventoryLog on the Home page. Create a Home that this account may read, with a InventoryLog that inventory_log.read_with_home admits for this account, then check that the collection page and the Home page list it.

- **Home staff: create persists the submitted values** (`spec/requests/homes/memberships_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home staff: create prevents another account from accessing protected records** (`spec/requests/homes/memberships_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home staff: create rejects a missing user without persisting changes** (`spec/requests/homes/memberships_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home staff: index lists accessible records** (`spec/requests/homes/memberships_spec.rb`): membership.read_with_home needs explicit setup for a Membership on the Home page. Create a Home that this account may read, with a Membership that membership.read_with_home admits for this account, then check that the collection page and the Home page list it.

- **Home staff: new accepts a permitted new-record request** (`spec/requests/homes/memberships_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home staff: new prevents another account from accessing protected records** (`spec/requests/homes/memberships_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: create persists the submitted values** (`spec/requests/homes/recipes_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: create prevents another account from accessing protected records** (`spec/requests/homes/recipes_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: create rejects a missing name without persisting changes** (`spec/requests/homes/recipes_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: index lists accessible records** (`spec/requests/homes/recipes_spec.rb`): recipe.shared_or_home_staff needs explicit setup for a Recipe on the Home page. Create a Home that this account may read, with a Recipe that recipe.shared_or_home_staff admits for this account, then check that the collection page and the Home page list it.

- **Home home recipe versions: index prevents another account from accessing protected records** (`spec/requests/homes/recipes_spec.rb`): recipe.shared_or_home_staff needs explicit setup for a Recipe on the Home page. Create a Home that this account may read, with another account's Recipe, then check that the collection page and the Home page leave it out.

- **Home home recipe versions: new accepts a permitted new-record request** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new prevents another account from accessing protected records** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new_based_on_options ignores a NUL byte in the search** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new_based_on_options lists at most 20 recipes** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new_based_on_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new_based_on_options matches % and _ in the search literally** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new_based_on_options never lists another account's recipes** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home home recipe versions: new_based_on_options refuses another account's parent** (`spec/requests/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home shopping lists: create persists the submitted values** (`spec/requests/homes/shopping_lists_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home shopping lists: create prevents another account from accessing protected records** (`spec/requests/homes/shopping_lists_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home shopping lists: create rejects a missing week_of without persisting changes** (`spec/requests/homes/shopping_lists_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home shopping lists: index lists accessible records** (`spec/requests/homes/shopping_lists_spec.rb`): shopping_list.read_with_home needs explicit setup for a ShoppingList on the Home page. Create a Home that this account may read, with a ShoppingList that shopping_list.read_with_home admits for this account, then check that the collection page and the Home page list it.

- **Home shopping lists: new accepts a permitted new-record request** (`spec/requests/homes/shopping_lists_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home shopping lists: new prevents another account from accessing protected records** (`spec/requests/homes/shopping_lists_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: create persists the submitted values** (`spec/requests/homes/stock_levels_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: create prevents another account from accessing protected records** (`spec/requests/homes/stock_levels_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: create rejects a missing supply_item without persisting changes** (`spec/requests/homes/stock_levels_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: index lists accessible records** (`spec/requests/homes/stock_levels_spec.rb`): stock_level.read_with_home needs explicit setup for a StockLevel on the Home page. Create a Home that this account may read, with a StockLevel that stock_level.read_with_home admits for this account, then check that the collection page and the Home page list it.

- **Home stock and ordering rules: new accepts a permitted new-record request** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new prevents another account from accessing protected records** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new_supply_item_options ignores a NUL byte in the search** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new_supply_item_options lists at most 20 supply items** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new_supply_item_options lists the supply items whose name contains the search, ignoring case** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new_supply_item_options matches % and _ in the search literally** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new_supply_item_options never lists another account's supply items** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home stock and ordering rules: new_supply_item_options refuses another account's parent** (`spec/requests/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: create persists the submitted values** (`spec/requests/homes/weekly_menus_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: create prevents another account from accessing protected records** (`spec/requests/homes/weekly_menus_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: create rejects a missing week_of without persisting changes** (`spec/requests/homes/weekly_menus_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: index lists accessible records** (`spec/requests/homes/weekly_menus_spec.rb`): weekly_menu.read_with_home needs explicit setup for a WeeklyMenu on the Home page. Create a Home that this account may read, with a WeeklyMenu that weekly_menu.read_with_home admits for this account, then check that the collection page and the Home page list it.

- **Home weekly menus: new accepts a permitted new-record request** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new prevents another account from accessing protected records** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new_standard_week_options ignores a NUL byte in the search** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new_standard_week_options lists at most 20 standard weeks** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new_standard_week_options lists the standard weeks whose name contains the search, ignoring case** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new_standard_week_options matches % and _ in the search literally** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new_standard_week_options never lists another account's standard weeks** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home weekly menus: new_standard_week_options refuses another account's parent** (`spec/requests/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Home: create redirects to a page that loads** (`spec/requests/homes_spec.rb`): create redirects to the Home show page, which checks home.owner_or_member while the create checks home.owner_only, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the create admits and home.owner_or_member denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **Home: update redirects to a page that loads** (`spec/requests/homes_spec.rb`): update redirects to the Home show page, which checks home.owner_or_member while the update checks home.owner_only, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and home.owner_or_member denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **InventoryLog: update redirects to a page that loads** (`spec/requests/inventory_logs_spec.rb`): update redirects to the InventoryLog show page, which checks inventory_log.read_with_home while the update checks inventory_log.owner_corrects, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and inventory_log.read_with_home denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **InventoryLog: update rejects a missing kind without persisting changes** (`spec/requests/inventory_logs_spec.rb`): this write needs input satisfying inventory_log.cost.only_for_receipts and its condition. Create qualifying records and request values, then add this request example.

- **MealService: update redirects to a page that loads** (`spec/requests/meal_services_spec.rb`): update redirects to the MealService show page, which checks meal_service.read_with_meal while the update checks meal_service.owner_corrects, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and meal_service.read_with_meal denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **Membership: update redirects to a page that loads** (`spec/requests/memberships_spec.rb`): update redirects to the Membership show page, which checks membership.read_with_home while the update checks membership.owner_manages, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and membership.read_with_home denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **MenuChangeRequest: reject moves status from requested to rejected** (`spec/requests/menu_change_requests_spec.rb`): MenuChangeRequest assigns planned_meal both related_planned_meal and related_planned_meal_2; setup cannot satisfy both. Create a menu change request in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **MenuChangeRequest: reject refuses another account** (`spec/requests/menu_change_requests_spec.rb`): MenuChangeRequest assigns planned_meal both related_planned_meal and related_planned_meal_2; setup cannot satisfy both. Create a menu change request in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **MenuChangeRequest: reject refuses status approved** (`spec/requests/menu_change_requests_spec.rb`): MenuChangeRequest assigns planned_meal both related_planned_meal and related_planned_meal_2; setup cannot satisfy both; MenuChangeRequest.status requires menu_change_request.status = "approved", but reaching it fires menu_change_request.status.approve, which First Draft did not write. Create a menu change request in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **MenuChangeRequest: reject sends a guest to sign in** (`spec/requests/menu_change_requests_spec.rb`): MenuChangeRequest assigns planned_meal both related_planned_meal and related_planned_meal_2; setup cannot satisfy both. Create a menu change request in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **Planned meal change requests: index lists accessible records** (`spec/requests/planned_meals/change_requests_spec.rb`): menu_change_request.read_with_meal needs explicit setup for a MenuChangeRequest on the PlannedMeal page. Create a PlannedMeal that this account may read, with a MenuChangeRequest that menu_change_request.read_with_meal admits for this account, then check that the collection page and the PlannedMeal page list it.

- **PurchaseOrder: cancel moves status from pending to cancelled** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: cancel refuses another account** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: cancel refuses status received** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: cancel sends a guest to sign in** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: place moves status from pending to placed** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: place refuses another account** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: place refuses status placed** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: place sends a guest to sign in** (`spec/requests/purchase_orders_spec.rb`): PurchaseOrder assigns home both related_home and related_home_2; setup cannot satisfy both. Create an order in that state that the account reaches through its details page, with the account and the values the example needs, then add this request example.

- **PurchaseOrder: update redirects to a page that loads** (`spec/requests/purchase_orders_spec.rb`): update redirects to the PurchaseOrder show page, which checks purchase_order.read_with_home while the update checks purchase_order.house_manager_places, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and purchase_order.read_with_home denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **Recipe ingredients: create persists the submitted values** (`spec/requests/recipes/ingredients_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: create prevents another account from accessing protected records** (`spec/requests/recipes/ingredients_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: create rejects a missing supply_item without persisting changes** (`spec/requests/recipes/ingredients_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: index lists accessible records** (`spec/requests/recipes/ingredients_spec.rb`): recipe_ingredient.read_with_recipe needs explicit setup for a RecipeIngredient on the Recipe page. Create a Recipe that this account may read, with a RecipeIngredient that recipe_ingredient.read_with_recipe admits for this account, then check that the collection page and the Recipe page list it.

- **Recipe ingredients: new accepts a permitted new-record request** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new prevents another account from accessing protected records** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new_supply_item_options ignores a NUL byte in the search** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new_supply_item_options lists at most 20 supply items** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new_supply_item_options lists the supply items whose name contains the search, ignoring case** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new_supply_item_options matches % and _ in the search literally** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new_supply_item_options never lists another account's supply items** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe ingredients: new_supply_item_options refuses another account's parent** (`spec/requests/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: create redirects to a page that loads** (`spec/requests/recipes_spec.rb`): create redirects to the Recipe show page, which checks recipe.shared_or_home_staff while the create checks recipe.library_owner_or_home_kitchen, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the create admits and recipe.shared_or_home_staff denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **Recipe: new accepts a permitted new-record request** (`spec/requests/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: new_based_on_options ignores a NUL byte in the search** (`spec/requests/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: new_based_on_options lists at most 20 recipes** (`spec/requests/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: new_based_on_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: new_based_on_options matches % and _ in the search literally** (`spec/requests/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: new_based_on_options never lists another account's recipes** (`spec/requests/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Recipe: update redirects to a page that loads** (`spec/requests/recipes_spec.rb`): update redirects to the Recipe show page, which checks recipe.shared_or_home_staff while the update checks recipe.library_owner_or_home_kitchen, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and recipe.shared_or_home_staff denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **Shopping list items to order: create persists the submitted values** (`spec/requests/shopping_lists/lines_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: create prevents another account from accessing protected records** (`spec/requests/shopping_lists/lines_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: create rejects a missing supply_item without persisting changes** (`spec/requests/shopping_lists/lines_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: index lists accessible records** (`spec/requests/shopping_lists/lines_spec.rb`): shopping_list_line.read_with_list needs explicit setup for a ShoppingListLine on the ShoppingList page. Create a ShoppingList that this account may read, with a ShoppingListLine that shopping_list_line.read_with_list admits for this account, then check that the collection page and the ShoppingList page list it.

- **Shopping list items to order: new accepts a permitted new-record request** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new prevents another account from accessing protected records** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new_supply_item_options ignores a NUL byte in the search** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new_supply_item_options lists at most 20 supply items** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new_supply_item_options lists the supply items whose name contains the search, ignoring case** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new_supply_item_options matches % and _ in the search literally** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new_supply_item_options never lists another account's supply items** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Shopping list items to order: new_supply_item_options refuses another account's parent** (`spec/requests/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **StandardMeal: destroy prevents a guest from accessing protected records** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: destroy prevents another account from accessing protected records** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: destroy removes the requested record** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit accepts a permitted edit request** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit prevents a guest from accessing protected records** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit prevents another account from accessing protected records** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options ignores a NUL byte in the search** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options lists at most 20 recipes** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options matches % and _ in the search literally** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options never lists another account's recipes** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options refuses a signed-out request** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_alternative_recipe_options refuses another account's record** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options ignores a NUL byte in the search** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options lists at most 20 recipes** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options matches % and _ in the search literally** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options never lists another account's recipes** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options refuses a signed-out request** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: edit_main_recipe_options refuses another account's record** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: update persists the submitted changes** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: update prevents a guest from accessing protected records** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: update prevents another account from accessing protected records** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: update rejects a missing day without persisting changes** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: update rejects an inaccessible alternative_recipe** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardMeal: update rejects an inaccessible main_recipe** (`spec/requests/standard_meals_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: create persists the submitted values** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: create prevents another account from accessing protected records** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: create rejects a missing day without persisting changes** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: index lists accessible records** (`spec/requests/standard_weeks/standard_meals_spec.rb`): standard_meal.read_with_week needs explicit setup for a StandardMeal on the StandardWeek page. Create a StandardWeek that this account may read, with a StandardMeal that standard_meal.read_with_week admits for this account, then check that the collection page and the StandardWeek page list it.

- **Standard menu week meals: new accepts a permitted new-record request** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new prevents another account from accessing protected records** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_alternative_recipe_options ignores a NUL byte in the search** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_alternative_recipe_options lists at most 20 recipes** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_alternative_recipe_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_alternative_recipe_options matches % and _ in the search literally** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_alternative_recipe_options never lists another account's recipes** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_alternative_recipe_options refuses another account's parent** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_main_recipe_options ignores a NUL byte in the search** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_main_recipe_options lists at most 20 recipes** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_main_recipe_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_main_recipe_options matches % and _ in the search literally** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_main_recipe_options never lists another account's recipes** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Standard menu week meals: new_main_recipe_options refuses another account's parent** (`spec/requests/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **StandardWeek: create persists the submitted values** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: create rejects a missing name without persisting changes** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: destroy prevents a guest from accessing protected records** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: destroy prevents another account from accessing protected records** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: destroy removes the requested record** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: edit accepts a permitted edit request** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: edit prevents a guest from accessing protected records** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: edit prevents another account from accessing protected records** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: new accepts a permitted new-record request** (`spec/requests/standard_weeks_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **StandardWeek: update persists the submitted changes** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: update prevents a guest from accessing protected records** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: update prevents another account from accessing protected records** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StandardWeek: update rejects a missing name without persisting changes** (`spec/requests/standard_weeks_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **StockLevel: update redirects to a page that loads** (`spec/requests/stock_levels_spec.rb`): update redirects to the StockLevel show page, which checks stock_level.read_with_home while the update checks stock_level.owner_sets_rules, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and stock_level.read_with_home denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **SupplyItem: create persists the submitted values** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: create rejects a missing name without persisting changes** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: destroy prevents a guest from accessing protected records** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: destroy prevents another account from accessing protected records** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: destroy removes the requested record** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: edit accepts a permitted edit request** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: edit prevents a guest from accessing protected records** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: edit prevents another account from accessing protected records** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: new accepts a permitted new-record request** (`spec/requests/supply_items_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **SupplyItem: update persists the submitted changes** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: update prevents a guest from accessing protected records** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: update prevents another account from accessing protected records** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **SupplyItem: update rejects a missing name without persisting changes** (`spec/requests/supply_items_spec.rb`): user.owns_a_home requires membership setup on the existing account. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: create persists the submitted values** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: create prevents another account from accessing protected records** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: create rejects a missing day without persisting changes** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the nested form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: index lists accessible records** (`spec/requests/weekly_menus/planned_meals_spec.rb`): planned_meal.read_with_menu needs explicit setup for a PlannedMeal on the WeeklyMenu page. Create a WeeklyMenu that this account may read, with a PlannedMeal that planned_meal.read_with_menu admits for this account, then check that the collection page and the WeeklyMenu page list it.

- **Weekly menu meals: new accepts a permitted new-record request** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new prevents another account from accessing protected records** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_alternative_recipe_options ignores a NUL byte in the search** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_alternative_recipe_options lists at most 20 recipes** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_alternative_recipe_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_alternative_recipe_options matches % and _ in the search literally** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_alternative_recipe_options never lists another account's recipes** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_alternative_recipe_options refuses another account's parent** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_main_recipe_options ignores a NUL byte in the search** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_main_recipe_options lists at most 20 recipes** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_main_recipe_options lists the recipes whose name contains the search, ignoring case** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_main_recipe_options matches % and _ in the search literally** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_main_recipe_options never lists another account's recipes** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **Weekly menu meals: new_main_recipe_options refuses another account's parent** (`spec/requests/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Create qualifying records and request values, then add this request example.

- **WeeklyMenu: update redirects to a page that loads** (`spec/requests/weekly_menus_spec.rb`): update redirects to the WeeklyMenu show page, which checks weekly_menu.read_with_home while the update checks weekly_menu.house_manager_plans, so this example's account may not be able to read it. Return the write to a page that every account it admits may read, then follow the redirect in this example and expect the page to load. An account that the update admits and weekly_menu.read_with_home denies lands on a page that does not load, so an example account that both Policies admit would hide that.

- **CensusEntry: update form browser coverage** (`spec/system/census_entries_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home census: create form browser coverage** (`spec/system/homes/census_entries_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home usage and receipts: create form browser coverage** (`spec/system/homes/inventory_logs_spec.rb`): this write needs input satisfying inventory_log.cost.only_for_receipts and its condition. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home staff: create form browser coverage** (`spec/system/homes/memberships_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home home recipe versions: create form browser coverage** (`spec/system/homes/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home shopping lists: create form browser coverage** (`spec/system/homes/shopping_lists_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home stock and ordering rules: create form browser coverage** (`spec/system/homes/stock_levels_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home weekly menus: create form browser coverage** (`spec/system/homes/weekly_menus_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home: create form browser coverage** (`spec/system/homes_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Home: update form browser coverage** (`spec/system/homes_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **InventoryLog: update form browser coverage** (`spec/system/inventory_logs_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **MealService: update form browser coverage** (`spec/system/meal_services_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Membership: update form browser coverage** (`spec/system/memberships_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **PlannedMeal: update form browser coverage** (`spec/system/planned_meals_spec.rb`): the protected return Reference also needs the form's separate record Policy setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **PurchaseOrder: update form browser coverage** (`spec/system/purchase_orders_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **RecipeIngredient: update form browser coverage** (`spec/system/recipe_ingredients_spec.rb`): the protected return Reference also needs the form's separate record Policy setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Recipe ingredients: create form browser coverage** (`spec/system/recipes/ingredients_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Recipe: create form browser coverage** (`spec/system/recipes_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied; the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Recipe: update form browser coverage** (`spec/system/recipes_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **ShoppingListLine: update form browser coverage** (`spec/system/shopping_list_lines_spec.rb`): the protected return Reference also needs the form's separate record Policy setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Shopping list items to order: create form browser coverage** (`spec/system/shopping_lists/lines_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **StandardMeal: update form browser coverage** (`spec/system/standard_meals_spec.rb`): the protected return Reference also needs the form's separate record Policy setup; user.owns_a_home requires membership setup on the existing account. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Standard menu week meals: create form browser coverage** (`spec/system/standard_weeks/standard_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied; user.owns_a_home requires membership setup on the existing account. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **StandardWeek: create form browser coverage** (`spec/system/standard_weeks_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied; the protected return page needs explicit qualifying record setup; user.owns_a_home requires membership setup on the existing account. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **StandardWeek: update form browser coverage** (`spec/system/standard_weeks_spec.rb`): the protected return page needs explicit qualifying record setup; user.owns_a_home requires membership setup on the existing account. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **StockLevel: update form browser coverage** (`spec/system/stock_levels_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **SupplyItem: create form browser coverage** (`spec/system/supply_items_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied; the protected return page needs explicit qualifying record setup; user.owns_a_home requires membership setup on the existing account. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **SupplyItem: update form browser coverage** (`spec/system/supply_items_spec.rb`): the protected return page needs explicit qualifying record setup; user.owns_a_home requires membership setup on the existing account. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **Weekly menu meals: create form browser coverage** (`spec/system/weekly_menus/planned_meals_spec.rb`): the new form needs explicit authorized record setup before editable inputs are supplied. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.

- **WeeklyMenu: update form browser coverage** (`spec/system/weekly_menus_spec.rb`): the protected return page needs explicit qualifying record setup. Add a system spec using qualifying records and browser input for this form; existing request coverage is separate.
