# Deploying to Render

The repo ships `render.yaml`: one **Render Free** Docker web service in the `ohio` region (AWS us-east-2),
with an external **Neon Free** Postgres database in the same AWS region. The cache, job queue, and Cable run inside
the one Puma process, so an idle app sends Neon no queries. This default intentionally lets the web service sleep.
Expect cold starts and lost background work when it does; choose always-on hosting before promising timely job
delivery or continuous availability.

The Blueprint explicitly sets `plan: free`. When adopting it for an existing deployment, retain that service's
chosen plan before syncing: the Blueprint can change the existing service's plan. Omitting `plan` preserves an
existing service's plan but selects a paid plan for a new service. To upgrade, change `plan` in `render.yaml`
and sync: the next sync overwrites a conflicting dashboard-only change. See [Render's plan rules][render-plan]
and [Blueprint sync controls][render-sync].

Ohio is the default because the initial apps and maintainers are centered around Chicago. If an application's
users are elsewhere, choose a nearer supported region before first deploy and change Render and Neon together.

Deploy each application from its own Render workspace. Render grants each workspace 750 Free instance hours a month
for all its Free web services, and when the hours run out, it suspends every one of them until the next month.
Custom domains are also counted per workspace: a Hobby workspace includes 2.

## Before inviting real users

Complete the bracketed details in `/privacy` and `/terms`: the operator's legal name, contact information, effective
date, hosting and other providers, and retention periods. Verify that the policies describe the application's actual
data collection, purposes, transfers, retention, and rights processes. Fill unknowns from real operating decisions;
do not invent practices or assume a jurisdiction. Add applicable law or a forum only when the owner has chosen it.
Keep the visible draft notice while details or statements remain unfinished.

Retain the policy text's source, license, and adaptation attribution when revising it. That attribution concerns the
covered policy text; it does not change the licenses of application code, branding, or third-party assets.

## First deploy

Render deploys a commit pushed to `main` automatically only after all of its GitHub checks pass
(`autoDeployTrigger: checksPass` in `render.yaml`). Once the service exists, `checksPass` gates automatic code
deploys from later pushes to `main`. A failed check did not hold back the deploy that creation starts, as the next
paragraph says. While `bin/ci` fails, for example while generated specs wait for behavior to be written, no code
change deploys automatically, and the service keeps whatever it deployed last.
[Code deploys and Blueprint sync](#code-deploys-and-blueprint-sync) explains the setting and its exceptions.

Creating the service also starts a deploy of `main`'s newest commit. Render's documentation does not say whether that
deploy waits for checks. In a test on 2026-11-25, creating the Blueprint deployed `main`'s newest commit even though
its `ci` check had failed; whether creation waits for a check still running was not tried. So both paths below create
the service only when every check on that commit has passed. Immediately before creating it, list the checks on
`main`'s newest commit. The list must include `ci success` and `production-smoke success`, and every other line must
end in `success`, `neutral`, or `skipped`; without a `ci` line, CI has not run on that commit yet. Replace
`<owner>/<repo>` with the GitHub repository you will select in Render:

```sh
gh api --paginate 'repos/<owner>/<repo>/commits/main/check-runs' --jq '.check_runs[] | "\(.name) \(.conclusion)"'
```

Push nothing to `main` until the service exists and waits for checks.

This section uses the Render dashboard. To deploy with the Neon and Render CLIs instead, follow
[Deploy from the command line](#deploy-from-the-command-line).

1. Push the repository to GitHub.
2. In Neon, create a **Free** project using **PostgreSQL 18 or newer** in **AWS us-east-2 (Ohio)**; generated tables use
   `uuidv7()`. Copy the direct connection string with
   connection pooling off (no `-pooler` in the hostname). `db:prepare` uses migration advisory locks and the
   application installs session-level query timeouts, both of which require a direct/session connection.
3. In Render, create a workspace for this app: open the workspace switcher, choose **New workspace**, select the
   **Hobby** plan (no monthly fee, one team member), and name it after the app. If the app already has a workspace,
   switch to it instead. Render allows five Hobby workspaces per account. If the form shows **Hobby** as
   **Limit reached** and selects **Pro** instead, do not create the workspace on Pro or any other paid plan. Switch
   to an existing workspace, preferably the one with the fewest Free web services; this app then shares that
   workspace's 750 Free instance hours. Apply the Blueprint in this workspace.
4. Confirm the checks on `main`'s newest commit, as above. Then, in Render, choose **New → Blueprint**, select the
   repository with `main` as its branch, paste the Neon string as `DATABASE_URL`, and paste a Resend API key as
   `RESEND_API_KEY` (see [Mail through Resend](#mail-through-resend)).
   They are the only prompted values; Render generates `SECRET_KEY_BASE`, and observability remains dormant
   until its optional keys are added later. Confirm that the proposed web service plan is **Free**. The Blueprint
   provisions no Render database.
5. Wait for the deploy. Confirm the intended commit is live in Render's Deploys page, then check the application's
   behavior and that `https://<your-app>.onrender.com/ready` returns 200.

Render regions are immutable after service creation. Recreate, rather than reconfigure, a service created in
the wrong region. Keep the database and service colocated: even a tiny app pays cross-region latency on every
query.

## Deploy from the command line

This path creates the same web service with the Render CLI's service commands and never reads `render.yaml`. Keep
the flags below in step with `render.yaml`. Those commands have no flag for the Blueprint's
`autoDeployTrigger: checksPass`, so step 5 sets it in the dashboard. Render CLI 2.35 and later can instead create
the Blueprint itself with the early-access `render ea blueprints create`, which reads `render.yaml`, trigger
included; Render says those commands may still change, and this guide has not tried them. Step 4 creates the service
and starts a deploy of `main` before step 5, so confirm the checks on `main`'s newest commit immediately before step
4, as [First deploy](#first-deploy) shows, and push nothing to `main` until step 5 is done. It needs the Neon CLI
(`neonctl`) and the Render CLI, both signed in (`neonctl auth`, `render login`). Run the commands from the
repository root.

1. Create a Render workspace for this app. The CLI cannot create workspaces, so in the Render dashboard open the
   workspace switcher, choose **New workspace**, select the **Hobby** plan (no monthly fee, one team member), and
   name it after the app. Render allows five Hobby workspaces per account. If the form shows **Hobby** as
   **Limit reached** and selects **Pro** instead, do not create the workspace on Pro or any other paid plan. Use an
   existing workspace, preferably the one with the fewest Free web services; this app then shares that workspace's
   750 Free instance hours. Then make the app's workspace the CLI's active workspace; `render login` does not
   choose one.

   ```sh
   render workspaces -o json --confirm
   render workspace set <workspace-id> --confirm
   ```

2. Give Render access to the GitHub repository; the CLI cannot do this. At
   https://github.com/apps/render/installations/new, install the Render GitHub app for the repository's account
   or organization, or add the repository to an existing installation. Without it, Render cannot read a private
   repository, and it deploys a public repository URL only manually, without auto-deploy. If Render cannot see the
   repository, connect GitHub for this workspace in the dashboard.
3. Create a Neon project with PostgreSQL 18 in AWS us-east-2, next to Render's `ohio` region. Note `project.id`
   in the output. If the command asks for an organization, rerun it with `--org-id` from `neonctl orgs list`.

   ```sh
   neonctl projects create --name <app> --region-id aws-us-east-2 --pg-version 18 -o json
   ```

4. Confirm the checks on `main`'s newest commit, then create the web service. Run this as one command so the three
   secrets stay in shell variables and out of the output. `neonctl connection-string` returns the direct connection
   string with `sslmode=require` by default. Do not add `--pooled`, even where Neon guidance prefers pooled URLs for
   web traffic: the application has one URL, and `db:prepare` runs through it at boot (see step 2 of
   [First deploy](#first-deploy)). Only a Blueprint generates `SECRET_KEY_BASE`, so `bin/rails secret` generates it
   here. Mail also needs `RESEND_API_KEY`: first run `read -rs RESEND_API_KEY` and paste a Resend API key, which
   keeps it out of the terminal (see [Mail through Resend](#mail-through-resend)).

   ```sh
   DATABASE_URL="$(neonctl connection-string --project-id <neon-project-id>)" &&
   SECRET_KEY_BASE="$(bin/rails secret)" &&
   render services create --name <app> --type web_service --runtime docker \
     --repo https://github.com/<owner>/<repo> --branch main \
     --plan free --region ohio --health-check-path /up --auto-deploy \
     --env-var "DATABASE_URL=$DATABASE_URL" --env-var "SECRET_KEY_BASE=$SECRET_KEY_BASE" \
     --env-var "RESEND_API_KEY=$RESEND_API_KEY" \
     --env-var PORT=80 --env-var RAILS_ENV=production \
     --env-var WEB_CONCURRENCY=0 --env-var RAILS_MAX_THREADS=3 --env-var DB_POOL=8 \
     --env-var RAILS_LOG_LEVEL=info \
     --env-var BUNDLE_WITHOUT=development:test \
     -o json
   ```

   Pass the `https://github.com/...` form of the repository, not an SSH remote. Without `--plan free`, Render
   creates a paid service. `--auto-deploy` turns on automatic deploys, which then run on every pushed commit; the
   CLI can only turn them on or off, so step 5 makes them wait for checks. In the output, `id` is the service ID and
   `serviceDetails.url` is the application URL. Use that URL: the `onrender.com` subdomain incorporates the name but
   can differ from it.
5. Make deploys wait for checks, as the Blueprint's `autoDeployTrigger: checksPass` does. `render services update`
   has only the on-or-off `--auto-deploy`, so on the service's **Settings** page in the dashboard, under
   **Auto-Deploy**, choose **After CI Checks Pass**.
6. Creating the service starts the first deploy, and the first Docker build takes several minutes. Do not run
   `render deploys create` meanwhile: depending on the workspace's overlapping-deploy policy, it cancels the build
   in progress or queues another. Repeat the first command until the newest deploy's status is `live`, or a
   failure such as `build_failed` or `update_failed`; read the logs with the second.

   ```sh
   render deploys list <service-id> -o json
   render logs --resources <service-id> -o text
   ```

   Once it is `live`, `curl -fsS <application-url>/ready` should succeed.

The CLI cannot change environment variables after creation: `render services update` has no option for them.
Change a value on the service's **Environment** page in the dashboard, or delete the service with
`render services delete <service-id> --confirm` and create it again.

## Code deploys and Blueprint sync

`autoDeployTrigger: checksPass`, or **After CI Checks Pass** in the service's Auto-Deploy setting, deploys a commit
pushed to the linked branch only after all of its GitHub checks pass. Render counts a check that concludes
`success`, `neutral`, or `skipped` as passed, and it deploys nothing for a commit with a failing check or with no
checks at all.

Dependabot can add a check of its own. Each time a Dependabot update job runs, on the schedule in
`.github/dependabot.yml` or for a security update, GitHub lists the job on whichever commit is `main`'s newest at that
moment, as a check named `Dependabot` from the `github-actions` app beside `ci`. A job that fails, for example a
security update that Dependabot cannot resolve within the current dependency constraints, leaves a failed check on
that commit. Render counts it and holds the commit back. In the 2026-11-25 test, a Dependabot job failed on a
directory with no manifest while `ci` and `production-smoke` passed, and Render did not deploy that commit. A
Dependabot job still running also delays the deploy until it finishes. If a commit whose CI passed does not deploy and
a failed `Dependabot` check is the reason, the owner or their agent can wait for the next push, which deploys if all
of its own checks pass; fix the dependency, when Dependabot cannot resolve the update; or deploy that commit by hand
with `render deploys create <service-id> --commit <sha>`, which leaves automatic deploys on. In the dashboard,
**Deploy a specific commit** turns them off, and **Deploy latest commit** deploys whatever is newest on `main`,
checked or not. GitHub does not re-run a Dependabot job from the Actions tab.

The setting governs automatic code deploys only. A manual deploy from the dashboard or `render deploys create` does
not wait for GitHub checks. To deploy each commit as soon as it is pushed, set `autoDeployTrigger: commit`, or
choose **On Commit**. Blueprint configuration sync is a separate path that this trigger does not control: a push
that changes a service setting in `render.yaml` deploys that change even while the commit's checks fail or are still
running. To hold such changes until CI passes, or to coordinate plan or environment changes, set **Auto Sync → No**
on the Blueprint's Settings page, then use **Manual Sync** when ready. See Render's [CI integration][render-ci] and
[Blueprint sync controls][render-sync].

After a deploy, verify the intended commit's successful, live deployment in Render and exercise the affected
behavior. A 200 from `/ready` proves that the responding instance can reach its database; it does not identify the
commit serving traffic. Render can keep serving the previous healthy deployment when the new one fails its
[health checks][render-health].

## The single-instance 512 MB runtime profile

The Blueprint settings are a coupled profile for one 512 MB Render Free instance:

- `WEB_CONCURRENCY=0` keeps Puma in single mode. Render otherwise supplies `1`, which starts a cluster master
  plus worker and wastes memory.
- `RAILS_MAX_THREADS=3` bounds request concurrency.
- Active Job uses the in-process `:async` adapter, with up to `RAILS_MAX_THREADS` job threads. Nothing polls the
  database between jobs, so Neon can scale to zero while the web service stays awake. Queued and running jobs are
  lost on every restart, deploy, and spin-down; work that must survive needs a durable queue such as Solid Queue
  on a profile that can afford its polling.
- Action Cable uses the in-process `async` adapter. Broadcasts reach WebSocket subscribers only when they come
  from the server process itself (requests and jobs do; a console or second instance does not).
- `Rails.cache` is a process-memory store capped by `CACHE_SIZE_MB` (32). Cached fragments and `rate_limit`
  counters reset on restart.
- Puma serves `$PORT` directly. Render's edge already terminates TLS and provides HTTP/2 and compression.
- `DB_POOL=8` leaves connection headroom for three request threads plus three job threads.
- jemalloc is preloaded and configured in the Docker image to return dirty pages promptly and limit arenas.
- `db:prepare` runs in the web entrypoint because Render Free has no coordinated pre-deploy command.

Size processes, threads, and database pools from measurements as the application grows. Moving to a paid plan
does not itself require a separate job worker. Multiple instances or a separate worker need shared, durable
backends for jobs, Cable, and the cache (Solid Queue/Cable/Cache or Redis-backed equivalents) and their own
migration, connection-budget, and deployment coordination.

The baseline does not install a request-wide timeout. Database statement and lock timeouts remain configured in
`config/database.yml`; choose additional operation timeouts and any request backstop for the application's workload
and deployment topology. Without a request backstop, a runaway request can continue occupying a Puma thread.

The memory profile came from deployed student apps, not an estimate: the incident sequence is recorded in
`appdev-projects/rails-8-template` [PR #22](https://github.com/appdev-projects/rails-8-template/pull/22)
(Puma cluster OOM), [PR #23](https://github.com/appdev-projects/rails-8-template/pull/23) (Solid Queue fork versus
async), and [PR #27](https://github.com/appdev-projects/rails-8-template/pull/27) (region colocation). Render's
[environment-variable documentation](https://render.com/docs/environment-variables) explains its injected Puma
concurrency, and its [Blueprint specification](https://render.com/docs/blueprint-spec) defines the plan, region,
and auto-deploy trigger. Render's
[instance-type reference](https://render.com/docs/compute-plans) records the current memory and CPU budgets.

Rails' [`rate_limit`](https://api.rubyonrails.org/v8.1.4/classes/ActionController/RateLimiting/ClassMethods.html)
defaults to `request.remote_ip`, which is the real client here because `config/application.rb` trusts Cloudflare's
published ranges (`config/cloudflare_ips.txt`). [Render forwards public requests through Cloudflare and load
balancers](https://render.com/articles/how-render-handles-ddos-attacks#reading-the-true-client-ip); without those
ranges `remote_ip` is a Cloudflare edge. Never key a limit on the first `X-Forwarded-For` field: Cloudflare appends
to whatever the client sent, so the first field is the client's choice. Refresh the ranges from
https://www.cloudflare.com/ips/ if Cloudflare changes them.

Neither proxy sets `Client-Ip` or `Forwarded`, so `config/application.rb` removes both before
`ActionDispatch::RemoteIp`. Otherwise a scanner that sends either one makes Rails raise `IpSpoofAttackError` above
the application's error pages, which returns a bare 500 and, with Rollbar on, reports an uncaught error
([rails/rails#46003](https://github.com/rails/rails/issues/46003)). Keep `ip_spoofing_check` on: Rack prefers
`Forwarded`, so with the check off and the header kept, a client chooses its own `remote_ip`. If a new host's proxy
sets one of these headers, revisit this removal along with the trusted ranges.

One exception is known. Cloudflare [documents](https://developers.cloudflare.com/fundamentals/reference/http-headers/#cf-connecting-ip-in-worker-subrequests)
that a Worker on another Cloudflare account reaches the app from `2a06:98c0:3600::103`, inside these ranges, so a
Worker that sets `X-Forwarded-For` can choose the address `remote_ip` reports. Treat an IP-keyed limit as a brake on
ordinary abuse, not as proof of who is calling.

## Secrets and encrypted credentials

The Blueprint generates a persistent `SECRET_KEY_BASE`; the command-line path sets one from `bin/rails secret`.
It signs cookies, sessions, and CSRF tokens and does not decrypt Rails credentials, so no master key is needed for
the baseline.

The Foundation deliberately ships no `config/credentials.yml.enc` or shared master key. If the application
later adopts encrypted credentials, run `bin/rails credentials:edit` to create a fresh pair for that application,
commit only the encrypted file, and add the generated `config/master.key` value to Render as
`RAILS_MASTER_KEY`. Never commit the key. You may then opt into `config.require_master_key = true`.

## Environment keys

`.env.example` documents application settings and optional local overrides. Production does not load dotenv files:
supply deployment values through Render. Its Blueprint prompts for `DATABASE_URL` and `RESEND_API_KEY`, generates
`SECRET_KEY_BASE`, and configures the runtime values marked below; the command-line path passes the same values
as flags. An absent or partial local `.env` does not indicate missing production configuration; Rails and the
relevant integrations validate the values they actually use.

| Key | Required? | What it does |
|---|---|---|
| `DATABASE_URL` | you provide | Direct Neon connection |
| `RESEND_API_KEY` | you provide | Resend API key that sends production mail |
| `MAIL_FROM` | optional (default sender) | Sender at a domain Resend has verified |
| `SECRET_KEY_BASE` | Blueprint-generated, or `bin/rails secret` | Cookie/session/CSRF signing |
| `WEB_CONCURRENCY` | Blueprint (`0`) | Puma single mode for the 512 MB profile |
| `RAILS_MAX_THREADS` | Blueprint (`3`) | Puma request threads |
| `DB_POOL` | Blueprint (`8`) | Shared Active Record connection ceiling |
| `CACHE_SIZE_MB` | optional (`32`) | Process-memory `Rails.cache` budget inside the 512 MB instance |
| `SENTRY_DSN` | optional | Activates error reporting to First Draft monitoring; absent is silent and dormant |
| `SENTRY_ENVIRONMENT` | optional (`production`) | Names the Sentry environment; set it on a staging copy |
| `ROLLBAR_ACCESS_TOKEN` | optional | Activates production error reporting; absent is silent and dormant |
| `ROLLBAR_ENV` | optional (Rails environment) | Overrides the Rollbar environment label |
| `SKYLIGHT_AUTHENTICATION` | optional | Activates production APM; absent is silent and dormant |
| `RAILS_LOG_LEVEL` | Blueprint (`info`) | Production log level |
| `APP_HOST` | optional (Render's `onrender.com` host) | Host for emailed links; set it to the custom domain after adding one |

Foundation remains production-domain-agnostic: it does not configure production Host Authorization or a canonical
host. A generic baseline does not know which public domains an application should serve. Before mapping a public
domain, configure the application's coordinated Render subdomain setting, host allowlist, and any canonical redirect.
Keep probes reaching their endpoints: Render uses a verified custom domain or the `onrender.com` host for `/up`;
Docker probes `/up` on `localhost`. Host rules can block them, and redirects can count as healthy without executing
the intended check. Verify a direct 200 from each endpoint after changing domain policy. See [Render health checks][render-health].
The exact GitHub Codespaces host admitted in development is a separate preview rule.

## Health, sleeping, and background work

- `/up` is process liveness and intentionally does not touch the database. Render's health check and Docker both
  use it. Render [probes every few seconds][render-health] for as long as the service runs, so a database-backed
  probe would keep Neon from ever reaching its five idle minutes. Deploys still prove the database: the
  entrypoint's `db:prepare` must succeed before Puma accepts traffic. When Neon is unavailable, `/up` keeps pages
  that need no data serving instead of having Render pull and restart the instance every minute.
- `/ready` performs a real database round-trip. Use it for a manual check or an infrequent external monitor.
- Neither route proves that a time-sensitive job has completed. Do not make delivery promises for push,
  scheduled email, or recurring work on this profile.

[Render Free][render-free] sleeps after 15 minutes without inbound traffic, and in-process jobs stop with the web
service: anything queued or scheduled with `set(wait_until:)` is lost, not resumed. Bots and crawlers usually keep a
public service awake anyway, and an external monitor on `/up` every few minutes keeps it awake deliberately (one
service uses about 730 of the workspace's 750 free instance-hours). Either is harmless for Neon only while idle
traffic sends it no queries:

- Render's health check and Docker use `/up`, never `/ready`.
- Jobs, Cable, and the cache live in the Puma process, so nothing polls the database.
- Signed-out pages must render without queries. Bots request public pages around the clock, and a single
  query per request (for example, looking up a current record for a nil user) keeps Neon awake.
  `spec/requests/anonymous_requests_spec.rb` guards Core's public pages; extend it as the application adds them.
  Forms bots love, such as signup and password recovery, follow the same rule: a page view may close the form
  for configuration that needs no query, but quota or budget counts belong on submission, after any bot
  challenge, so an unverified bot POST never queries either.

Measured on an application built from this Core (firstdraft/firstdraft#808), Neon then [scales to
zero][neon-sleep] about five minutes after the last real query even while the web service stays awake. Before
these changes, the same application spent 61 of its 100 monthly CU-hours in two weeks. Neon Free caps monthly
compute and transfer; exhausting either suspends the database until the next billing period or an upgrade. Check
[Neon's current allowances][neon-plans] as usage grows.

`spec/lib/runtime_configuration_spec.rb` keeps production Action Cable on the in-process adapter. Change it with
any deliberate move to a shared adapter for multiple processes.

### Recurring tasks

Core schedules nothing. To add a recurring task on this profile, start a
[rufus-scheduler](https://github.com/jmettraux/rufus-scheduler) thread from an initializer only when
`Rails.env.production? && defined?(Rails::Server)`, so consoles, runners, and migrations never start it, and have each
tick enqueue an Active Job. Each tick that queries wakes Neon for about five minutes: an hourly task costs about 15
of the 100 free CU-hours a month, a daily one under 1. Ticks are skipped while the service sleeps, and a deploy
briefly runs the old and new instances together, so a tick can fire twice. Keep every task idempotent and
tolerant of a missed run.

The container filesystem is ephemeral, and this application does not load Active Storage. To accept uploads,
uncomment `require "active_storage/engine"` in `config/application.rb`, run `bin/rails active_storage:install`,
and set `config.active_storage.service` in each environment to a service declared in a new
`config/storage.yml`. Production needs external object storage, not the container's disk.

Neon's free storage holds application rows only; the cache, queue, and Cable live in process memory.
## Mail through Resend

Production sends mail through [Resend](https://resend.com)'s HTTP API with the `resend` gem.
`config/environments/production.rb` selects its Action Mailer delivery method, and `config/initializers/resend.rb`
reads `RESEND_API_KEY` when a message is sent. Boot, the Dockerfile's asset precompilation, and
`bin/production-smoke` need no key; the first message sent without one raises a `KeyError` naming `RESEND_API_KEY`.
Development and test keep Action Mailer's defaults, and tests collect messages in `ActionMailer::Base.deliveries`.
The HTTP API uses none of the SMTP ports that [Render Free blocks](https://render.com/docs/free).

`ApplicationMailer` sends every message, Account mail included, from `MAIL_FROM`. Until you set it, mail comes from
Resend's test sender, `onboarding@resend.dev`, which delivers only to the email address that owns your Resend
account. Resend refuses other recipients with a `403` error that says to verify a domain
([Resend: 403 error](https://resend.com/docs/knowledge-base/403-error-resend-dev-domain)).

Before sending mail to other people:

1. Create a Resend account and an API key in its dashboard. Paste the key as `RESEND_API_KEY` when the Blueprint
   asks for it, or add it to the Render service's environment later.
2. In Resend's **Domains** page, add the domain to send from
   ([Resend: add a domain](https://resend.com/docs/add-a-domain)). Resend recommends a subdomain, such as
   `updates.<your-domain>`. Add the DKIM and SPF records it lists at your DNS provider exactly as shown, then wait
   until Resend reports the domain verified: often within 15 minutes, occasionally up to 72 hours.
3. Add a DMARC record for the domain, starting with `p=none`
   ([Resend: DMARC](https://resend.com/docs/dashboard/domains/dmarc)).
4. Set `MAIL_FROM` on the Render service to a sender at the verified domain, such as `hello@updates.<your-domain>`.

Resend's Free plan sends 100 emails a day and 3,000 a month, and each recipient counts as one email
([Resend: quotas and limits](https://resend.com/docs/knowledge-base/account-quotas-and-limits)). When a quota stops
a send, Resend returns a `429` error and does not queue or retry the email, so the request that sent it fails. Check
[Resend's pricing](https://resend.com/pricing) before your mail volume grows.

## Account email

Signup and email changes send no mail. A new Account is open and signed in as soon as it is created, and a
signed-in person changes their email by confirming their current password. The application can therefore
deploy and accept signups before any email provider is configured. Signup does not confirm that a person
controls the email address they enter.

Password-reset and unlock messages still go through Action Mailer from Rodauth's after-commit delivery hook, inside
the request, and production delivers them through Resend, as [Mail through Resend](#mail-through-resend) describes.
Until Resend is set up, those messages cannot be delivered: a person who forgets their password cannot reset it, and
a locked Account stays locked until its 24-hour lockout expires. The request that would send one shows the error
page instead. Generated tests use Action Mailer's test adapter. Production builds their links from `APP_HOST` or
Render's hostname. This Foundation does not prove a verified sender, bounce handling, or delivery monitoring.

Before relying on password reset or unlock in production:

1. Confirm the host for emailed links. `config.action_mailer.default_url_options` in
   `config/environments/production.rb` reads the `APP_HOST` environment variable, or Render's `onrender.com`
   hostname when `APP_HOST` is unset. After adding a custom domain, set `APP_HOST` to that hostname on the
   Render service. Neither value proves DNS, TLS, host authorization, or external reachability.
2. Set `RESEND_API_KEY` and a verified `MAIL_FROM`, as [Mail through Resend](#mail-through-resend) describes.
   `RodauthMailer` sends from `ApplicationMailer`'s sender, like every other mailer.
3. Watch Resend's errors. Each message is sent inside its request, after the Account change commits, because
   production's in-process job queue would lose a queued message on restart. The person waits for Resend:
   Net::HTTP waits up to 60 seconds for each connection, write, and read, and the `resend` gem offers no
   setting to shorten them, so a slow or hung Resend API can hold that request for a minute or longer. A
   delivery error shows the error page although the change is saved, and nothing retries the message.
   While delivery fails, as it does until Resend is set up, a password-reset request or an unlock request shows the
   error page when it would send mail and the usual page when it would not, so anyone can tell which addresses
   would get mail: an open Account for a password-reset request and an Account with an outstanding unlock key for
   an unlock request. A request within Rodauth's five-minute resend cooldown sends none. Once mail is delivered, a
   request that sends it still takes longer, which can reveal the same.
4. Handle bounces and complaints, then prove one externally delivered reset and unlock link against the production
   host.

Until this checklist is complete, generated source and local tests do not establish production mail delivery.

### Mail volume and abuse controls

Password-reset requests (`/reset-password-request`) and unlock requests (`/unlock-account-request`) can send
mail. Rodauth applies five-minute per-account resend cooldowns to both; these do not bound total sends across
many accounts. Signup sends no mail, but nothing limits how many Accounts one client can create.

Before enabling these mail flows, review Resend's quota and usage alerts. Add application-specific
endpoint controls, including on signup, with Rails'
[`rate_limit`](https://api.rubyonrails.org/classes/ActionController/RateLimiting/ClassMethods.html)
when needed. Check trusted client IP handling before using per-IP limits: a classroom or office may share one
public address, and rejected attempts also count. A burst limit alone does not protect a daily provider quota.
This application adds no aggregate mail limit.


[render-plan]: https://render.com/docs/blueprint-spec#plan
[render-ci]: https://render.com/docs/deploys#integrating-with-ci
[render-sync]: https://render.com/docs/infrastructure-as-code#disabling-automatic-sync
[render-health]: https://render.com/docs/health-checks
[render-free]: https://render.com/docs/free
[neon-sleep]: https://neon.com/docs/introduction/scale-to-zero
[neon-plans]: https://neon.com/docs/introduction/plans
