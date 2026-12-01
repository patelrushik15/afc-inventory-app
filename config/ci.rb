# Run using bin/ci
#
#   bin/ci               every group, in the order below: the full gate
#   bin/ci checks        one group
#   bin/ci specs system  several groups, still in the order below
#
# A group expects setup to have run, and specs and system use the assets that
# checks builds. GitHub Actions runs each group as its own step.
#
# Rails 8.1 ignores bin/ci's arguments, so the lines after GROUPS select groups.
# They match names exactly, fail on an unknown name instead of running the whole
# gate, and leave arguments that start with "-" to Rails. They define no `group`
# method, because Rails 8.2 adds one. Once Rails selects groups itself, write
# each entry below as a `group` block inside CI.run, delete those lines, and
# switch callers to Rails' syntax: the open rails/rails#58333 takes
# `bin/ci -g checks` and ignores a bare `checks`, which would run every group.
GROUPS = {
  "setup" => proc do
    step "Setup", "bin/setup --skip-server"
  end,

  "checks" => proc do
    step "Security: Gem audit", "bin/bundler-audit"
    # Runtime dependencies only: development tools such as the shadcn CLI can carry
    # advisories with no fix to adopt, which would otherwise hold the gate red.
    step "Security: JS dependency audit", "npm audit --audit-level=high --omit=dev"
    step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"

    step "Style: StandardRB", "bundle exec standardrb"

    step "Style: ERB (defaults + HardCodedString)", "bundle exec erb_lint --lint-all"
    step "Style: Biome JS/CSS and TypeScript", "npm run check"

    step "Schema: active_record_doctor", "bin/rails active_record_doctor"
    step "Assets: JavaScript", "npm run build"
    step "Assets: CSS", "npm run build:css"
  end,

  "specs" => proc do
    step "Tests: RSpec", "bundle exec rspec --exclude-pattern 'spec/system/**/*_spec.rb'"
    step "Tests: Seeds", "env RAILS_ENV=test bin/rails db:seed:replant"
  end,

  "system" => proc do
    step "Tests: System", "bundle exec rspec spec/system"
  end
}.freeze

requested = ARGV.reject { |argument| argument.start_with?("-") }
unknown = requested - GROUPS.keys
raise ArgumentError, "bin/ci: unknown group #{unknown.join(", ")}. Groups: #{GROUPS.keys.join(", ")}." if unknown.any?
selected = requested.empty? ? GROUPS.keys : GROUPS.keys & requested

CI.run "Continuous Integration", "Groups: #{selected.join(", ")}" do
  selected.each { |name| instance_eval(&GROUPS.fetch(name)) }

  # Optional: set a green GitHub commit status to unblock PR merge.
  # Requires the `gh` CLI and `gh extension install basecamp/gh-signoff`.
  # if requested.empty? && success?
  #   step "Signoff: All systems go. Ready for merge and deploy.", "gh signoff"
  # else
  #   failure "Signoff: CI failed. Do not merge or deploy.", "Fix the issues and try again."
  # end
end
