require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

repo_root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
billing_workflow = YAML.load_file(File.join(repo_root, ".github/workflows/billing-guard.yml"))
pages_workflow = YAML.load_file(File.join(repo_root, ".github/workflows/pages.yml"))

pages_if = pages_workflow.dig("jobs", "build-and-deploy", "if").to_s
unless pages_if.include?("github.event.workflow_run.event == 'push'") &&
       pages_if.include?("github.event.workflow_run.head_repository.full_name == github.repository")
  abort "pages.yml must restrict workflow_run checkout and cache access to same-repository push runs"
end

unless billing_workflow.dig("concurrency", "group") == "billing-guard" &&
       billing_workflow.dig("concurrency", "cancel-in-progress") == false
  abort "billing-guard.yml must serialize runs with concurrency group 'billing-guard' and cancel-in-progress: false"
end

steps = billing_workflow.dig("jobs", "check-billing", "steps")
query_step = steps.find { |s| s["id"] == "usage" }
abort "billing-guard.yml is missing the usage step" unless query_step
alert_step = steps.find { |s| s["name"] == "Open or update alert issue" }
abort "billing-guard.yml is missing the alert issue step" unless alert_step
unless alert_step.dig("env", "GH_REPO") == "${{ github.repository }}"
  abort "billing-guard.yml alert step must set GH_REPO to ${{ github.repository }} so gh works without checkout"
end
reconcile_step = steps.find { |s| s["name"] == "Reconcile open alert issues" }
abort "billing-guard.yml is missing the Reconcile open alert issues step" unless reconcile_step
unless reconcile_step["if"].to_s.include?("steps.usage.outputs.status == 'clean'")
  abort "billing-guard.yml reconcile step must run only when steps.usage.outputs.status == 'clean'"
end
unless reconcile_step.dig("env", "GH_REPO") == "${{ github.repository }}"
  abort "billing-guard.yml reconcile step must set GH_REPO to ${{ github.repository }} so gh works without checkout"
end
unless reconcile_step.dig("env", "RUN_URL").to_s.include?("/actions/runs/")
  abort "billing-guard.yml reconcile step must expose RUN_URL with the workflow run link"
end
env_defaults = billing_workflow.dig("jobs", "check-billing", "env")

scenarios = [
  [
    "private-repo threshold with public repos reporting grossAmount > 0 excluded",
    {
      usageItems: [
        {product: "Actions", sku: "Actions Linux", unitType: "minutes", quantity: 2050, grossAmount: 16.4, netAmount: 0.0, repositoryName: "Reproducible_state_task_network_problem"},
        {product: "Actions", sku: "Actions MacOS", unitType: "minutes", quantity: 20, grossAmount: 1.6, netAmount: 0.0, repositoryName: "QuantumChemistryViaIsing"},
        {product: "Actions", sku: "Actions Linux", unitType: "minutes", quantity: 5000, grossAmount: 30.0, netAmount: 0.0, repositoryName: "pyomo"},
        {product: "Actions", sku: "Actions Linux", unitType: "minutes", quantity: 500, grossAmount: 3.0, netAmount: 0.0, repositoryName: "SECQUOIA.github.io"}
      ]
    },
    %w[pyomo SECQUOIA.github.io],
    "billable",
    "2250"
  ],
  [
    "lowercase actions/Minutes below threshold with high public usage excluded",
    {
      usageItems: [
        {product: "actions", sku: "Actions Linux", unitType: "Minutes", quantity: 400, grossAmount: 3.2, netAmount: 0.0, repositoryName: "Reproducible_state_task_network_problem"},
        {product: "actions", sku: "Actions Windows", unitType: "Minutes", quantity: 50, grossAmount: 0.8, netAmount: 0.0, repositoryName: "QuantumChemistryViaIsing"},
        {product: "actions", sku: "Actions Linux", unitType: "Minutes", quantity: 9000, grossAmount: 54.0, netAmount: 0.0, repositoryName: "TenSolver.jl"}
      ]
    },
    %w[TenSolver.jl],
    "clean",
    "500"
  ]
]

scenarios.each do |name, payload, public_repos, expected_status, expected_equiv|
  Dir.mktmpdir("billing-guard-test-") do |dir|
    bin = File.join(dir, "bin")
    FileUtils.mkdir_p(bin)
    File.write(File.join(dir, "payload.json"), JSON.generate(payload))
    File.write(File.join(dir, "fixture_public_repos.txt"), public_repos.join("\n") + "\n")
    File.write(File.join(bin, "gh"), <<~'BASH')
      #!/bin/bash
      if [[ "$*" == *"repos?type=public"* ]]; then
        cat fixture_public_repos.txt
      else
        cat payload.json
      fi
    BASH
    FileUtils.chmod("+x", File.join(bin, "gh"))
    output_file = File.join(dir, "github_output.txt")
    File.write(output_file, "")
    env = env_defaults.merge(
      "PATH" => "#{bin}:#{ENV.fetch("PATH")}",
      "GITHUB_OUTPUT" => output_file
    )
    out, status = Open3.capture2e(env, "bash", "-c", query_step["run"], chdir: dir)
    abort "#{name} failed (#{status.exitstatus}):\n#{out}" unless status.success?
    outputs = File.read(output_file).lines.map(&:chomp).to_h { |line| line.split("=", 2) }
    unless outputs["status"] == expected_status && outputs["equiv_minutes"] == expected_equiv
      abort "#{name}: expected status=#{expected_status} equiv_minutes=#{expected_equiv}, got #{outputs.inspect}"
    end
  end
end

ALERT_TITLE = "Billable GitHub usage or Actions quota warning on SECQUOIA"

def write_paginated_json(path, pages)
  # Simulates `gh api --paginate` concatenated JSON arrays when multiple pages exist.
  content = pages.map { |page| JSON.generate(page) }.join("\n") + "\n"
  File.write(path, content)
end

def run_alert_step(alert_step, env_defaults, existing_pages:, total:, equiv:, year:, month:, breakdown: nil)
  Dir.mktmpdir("billing-guard-alert-test-") do |dir|
    bin = File.join(dir, "bin")
    FileUtils.mkdir_p(bin)
    calls_log = File.join(dir, "gh_calls.log")
    captured_body = File.join(dir, "captured_body.md")
    write_paginated_json(File.join(dir, "fixture_open_issues.json"), existing_pages)
    File.write(File.join(dir, "breakdown.md"), breakdown) if breakdown
    File.write(File.join(bin, "gh"), <<~'BASH')
      #!/bin/bash
      ruby -rjson -e 'puts JSON.generate(ARGV)' -- "$@" >> "$CALLS_LOG"
      if [[ "$1" == "api" ]]; then
        cat fixture_open_issues.json
        exit 0
      fi
      body_file=""
      args=("$@")
      for ((i=0; i<${#args[@]}; i++)); do
        if [[ "${args[$i]}" == "--body-file" ]]; then
          body_file="${args[$((i+1))]}"
        fi
      done
      if [[ -n "$body_file" && -f "$body_file" ]]; then
        cp "$body_file" "$CAPTURED_BODY"
      fi
    BASH
    FileUtils.chmod("+x", File.join(bin, "gh"))
    env = env_defaults.merge(
      "PATH" => "#{bin}:#{ENV.fetch("PATH")}",
      "CALLS_LOG" => calls_log,
      "CAPTURED_BODY" => captured_body,
      "GH_REPO" => "SECQUOIA/SECQUOIA.github.io",
      "GH_TOKEN" => "dummy",
      "TOTAL" => total,
      "EQUIV_MINUTES" => equiv,
      "YEAR" => year,
      "MONTH" => month
    )
    out, status = Open3.capture2e(env, "bash", "-c", alert_step["run"], chdir: dir)
    abort "alert step failed (#{status.exitstatus}):\n#{out}" unless status.success?
    calls = File.read(calls_log).lines.map { |line| JSON.parse(line) }
    body = File.file?(captured_body) ? File.read(captured_body) : ""
    [calls, body]
  end
end

# 1. Verify paginated REST listing, explicit --repo on gh issue mutations, and sticky paid marker when TOTAL > 0.
calls, paid_body = run_alert_step(
  alert_step, env_defaults,
  existing_pages: [[]], total: "69.33", equiv: "500", year: "2026", month: "11",
  breakdown: "| ghas | Secret Protection | $69.33 |\n"
)
unless calls.length == 2 &&
       calls[0][0] == "api" && calls[0].include?("--paginate") &&
       calls[1][0..1] == %w[issue create] &&
       calls[1].each_cons(2).include?(["--repo", "SECQUOIA/SECQUOIA.github.io"])
  abort "alert step did not paginate REST issues and create with --repo: #{calls.inspect}"
end
unless paid_body.include?("<!-- billing-guard -->") && paid_body.include?("<!-- billing-guard-paid -->")
  abort "expected sticky paid marker in >$0 alert body:\n#{paid_body}"
end

# 2. Verify a new-month alert never overwrites an open prior-month >$0 alert (#218).
prior_paid_issue = {
  number: 218,
  title: ALERT_TITLE,
  user: {login: "github-actions[bot]"},
  body: "<!-- billing-guard -->\n\n**$69.33** net billable usage and **2397.3 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-11.\n\n### Net Billable Usage\n\n| ghas | Secret Protection | $63.33 |\n"
}
calls, quota_body = run_alert_step(
  alert_step, env_defaults,
  existing_pages: [[prior_paid_issue]], total: "0", equiv: "2400", year: "2026", month: "12"
)
unless calls.length == 2 && calls[1][0..1] == %w[issue create]
  abort "alert step must NOT overwrite prior-month >$0 alert #218 in a new month; calls=#{calls.inspect}"
end
if quota_body.include?("<!-- billing-guard-paid -->")
  abort "quota-only $0 alert must NOT include sticky paid marker:\n#{quota_body}"
end

# 3a. Same-month >$0 alert (with breakdown) takes explicit precedence over prior-month $0 alert and non-bot spoof across pages.
spoof_issue = {
  number: 999,
  title: ALERT_TITLE,
  user: {login: "some-user"},
  body: "<!-- billing-guard -->\n\n**$69.33** net billable usage and **2300 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-12."
}
prior_quota_issue = {
  number: 239,
  title: ALERT_TITLE,
  user: {login: "github-actions[bot]"},
  body: "<!-- billing-guard -->\n\n**$0** net billable usage and **2300 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-11."
}
same_month_paid_issue = {
  number: 240,
  title: ALERT_TITLE,
  user: {login: "github-actions[bot]"},
  body: "<!-- billing-guard -->\n\n**$69.33** net billable usage and **2300 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-12.\n\n### Net Billable Usage\n\n| ghas | Secret Protection | $69.33 |\n"
}
# Place prior_quota_issue on page 1 and same_month_paid_issue on page 2 to prove multi-page merge + current-period precedence.
calls, updated_240_body = run_alert_step(
  alert_step, env_defaults,
  existing_pages: [[spoof_issue, prior_quota_issue], [same_month_paid_issue]],
  total: "0", equiv: "2500", year: "2026", month: "12"
)
unless calls.length == 2 && calls[1][0..1] == %w[issue edit] && calls[1].include?("240")
  abort "alert step should prioritize same-month >$0 issue #240 over prior-month $0 #239 and non-bot #999; calls=#{calls.inspect}"
end
unless updated_240_body.include?("<!-- billing-guard-paid -->")
  abort "updating same-month paid issue #240 with $0 must preserve sticky <!-- billing-guard-paid --> marker:\n#{updated_240_body}"
end

# 3b. Prior-month $0 quota-only alert is reused when no current-month alert exists.
calls, _reused_body = run_alert_step(
  alert_step, env_defaults,
  existing_pages: [[prior_paid_issue, prior_quota_issue]],
  total: "0", equiv: "2450", year: "2026", month: "12"
)
unless calls.length == 2 && calls[1][0..1] == %w[issue edit] && calls[1].include?("239")
  abort "alert step should reuse prior-month $0 quota-only alert #239; calls=#{calls.inspect}"
end

def run_reconcile_step(
  reconcile_step,
  env_defaults,
  open_pages:,
  comments_by_issue: {},
  total: "0",
  equiv: "1064",
  year: "2026",
  month: "12",
  fail_comment_for: nil,
  expect_failure: false
)
  Dir.mktmpdir("billing-guard-reconcile-test-") do |dir|
    bin = File.join(dir, "bin")
    FileUtils.mkdir_p(bin)
    calls_log = File.join(dir, "gh_calls.log")
    comments_dir = File.join(dir, "posted_comments")
    FileUtils.mkdir_p(comments_dir)
    write_paginated_json(File.join(dir, "fixture_open_issues.json"), open_pages)
    comments_by_issue.each do |num, pages|
      normalized_pages = pages.first.is_a?(Array) ? pages : [pages]
      write_paginated_json(File.join(dir, "fixture_comments_#{num}.json"), normalized_pages)
    end
    File.write(File.join(bin, "gh"), <<~'BASH')
      #!/bin/bash
      ruby -rjson -e 'puts JSON.generate(ARGV)' -- "$@" >> "$CALLS_LOG"
      if [[ "$1" == "api" ]]; then
        for arg in "$@"; do
          if [[ "$arg" == *"/issues?state=open"* ]]; then
            cat fixture_open_issues.json
            exit 0
          elif [[ "$arg" =~ /issues/([0-9]+)/comments ]]; then
            num="${BASH_REMATCH[1]}"
            if [[ -f "fixture_comments_${num}.json" ]]; then
              cat "fixture_comments_${num}.json"
            else
              echo "[]"
            fi
            exit 0
          fi
        done
      elif [[ "$1 $2" == "issue comment" ]]; then
        issue_num=""
        body_file=""
        shift 2
        while [[ $# -gt 0 ]]; do
          case "$1" in
            --repo) shift 2 ;;
            --body-file) body_file="$2"; shift 2 ;;
            *) issue_num="$1"; shift ;;
          esac
        done
        if [[ -n "${FAIL_COMMENT_FOR:-}" && "$issue_num" == "$FAIL_COMMENT_FOR" ]]; then
          echo "simulated transient comment failure for #${issue_num}" >&2
          exit 1
        fi
        cp "$body_file" "$COMMENTS_DIR/comment_${issue_num}.md"
      fi
    BASH
    FileUtils.chmod("+x", File.join(bin, "gh"))
    env = env_defaults.merge(
      "PATH" => "#{bin}:#{ENV.fetch("PATH")}",
      "CALLS_LOG" => calls_log,
      "COMMENTS_DIR" => comments_dir,
      "FAIL_COMMENT_FOR" => fail_comment_for.to_s,
      "GH_REPO" => "SECQUOIA/SECQUOIA.github.io",
      "GH_TOKEN" => "dummy",
      "TOTAL" => total,
      "EQUIV_MINUTES" => equiv,
      "YEAR" => year,
      "MONTH" => month,
      "RUN_URL" => "https://github.com/SECQUOIA/SECQUOIA.github.io/actions/runs/48497138969"
    )
    out, status = Open3.capture2e(env, "bash", "-c", reconcile_step["run"], chdir: dir)
    if expect_failure
      abort "expected reconcile step to exit non-zero on mutation error, got 0:\n#{out}" if status.success?
    else
      abort "reconcile step failed (#{status.exitstatus}):\n#{out}" unless status.success?
    end
    recorded_calls = File.read(calls_log).lines.map { |line| JSON.parse(line) }
    posted = {}
    Dir.glob(File.join(comments_dir, "comment_*.md")).each do |f|
      num = File.basename(f)[/comment_(\d+)\.md/, 1].to_i
      posted[num] = File.read(f)
    end
    [recorded_calls, posted, out]
  end
end

# 4. Round-trip + multi-page reconcile exercising every safety boundary simultaneously:
#    Includes real generated `updated_240_body` (from Test 3a) to prove sticky paid marker prevents auto-close!
reconcile_page_1 = [
  {
    number: 218,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    body: "<!-- billing-guard -->\n\n**$69.33** net billable usage and **2397.3 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-11.\n\n### Net Billable Usage\n\n| ghas | Secret Protection | $63.33 |\n"
  },
  {
    number: 240,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    body: updated_240_body
  },
  {
    number: 250,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    body: "<!-- billing-guard -->\n\n**$0** net billable usage and **2400 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-11.\n\n### Private-Repo Actions Quota Usage\n"
  },
  {
    number: 251,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    body: "<!-- billing-guard -->\n\nUnexpected custom format without net total."
  }
]
reconcile_page_2 = [
  {
    number: 252,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    body: "<!-- billing-guard -->\n\n**$0** net billable usage and **2300 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-11.\n\n### Net Billable Usage\n"
  },
  {
    number: 253,
    title: ALERT_TITLE,
    user: {login: "bernalde"},
    body: "<!-- billing-guard -->\n\n**$0** net billable usage and **2300 / 3000** private-repo equivalent Actions minutes have accrued on `SECQUOIA` in 2026-11."
  },
  {
    number: 254,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    pull_request: {url: "https://api.github.com/repos/SECQUOIA/SECQUOIA.github.io/pulls/254"},
    body: "<!-- billing-guard -->\n\n**$0** net billable usage."
  },
  {
    number: 255,
    title: ALERT_TITLE,
    user: {login: "github-actions[bot]"},
    body: "**$0** net billable usage."
  }
]

# Prior-month bot comment (2026-11) AND spoofed human comment (2026-12) must NOT block the 2026-12 bot update on #218.
calls, posted, _out = run_reconcile_step(
  reconcile_step, env_defaults,
  open_pages: [reconcile_page_1, reconcile_page_2],
  comments_by_issue: {
    218 => [
      [{user: {login: "github-actions[bot]"}, body: "<!-- billing-guard-clean:2026-11 -->\nPrior month."}],
      [{user: {login: "someone"}, body: "<!-- billing-guard-clean:2026-12 -->"}]
    ]
  }
)

api_calls = calls.select { |argv| argv[0] == "api" }
unless api_calls.all? { |argv| argv.include?("--paginate") }
  abort "all reconcile gh api calls must pass --paginate: #{api_calls.inspect}"
end
issue_mutation_calls = calls.select { |argv| argv[0] == "issue" }
unless issue_mutation_calls.all? { |argv| argv.each_cons(2).include?(["--repo", "SECQUOIA/SECQUOIA.github.io"]) }
  abort "reconcile step did not pass --repo to all gh issue calls: #{issue_mutation_calls.inspect}"
end

closed_nums = calls.select { |argv| argv[0..1] == %w[issue close] }.map { |argv| argv.find { |a| a.match?(/\A\d+\z/) }.to_i }
unless closed_nums == [250]
  abort "expected ONLY quota-only $0 alert #250 to be closed, got closed=#{closed_nums.inspect}"
end
close_250 = calls.find { |argv| argv[0..1] == %w[issue close] && argv.include?("250") }
unless close_250.each_cons(2).include?(["--reason", "completed"])
  abort "reconcile close call for #250 missing --reason completed: #{close_250.inspect}"
end

unless posted.keys.sort == [218, 240, 250, 251, 252]
  abort "expected comments on [218, 240, 250, 251, 252] only (ignoring non-bot/PR/unmarked), got #{posted.keys.sort.inspect}"
end
unless posted[218].include?("<!-- billing-guard-clean:2026-12 -->") &&
       posted[218].include?("$69.33") &&
       posted[218].include?("2026-11") &&
       posted[218].include?("1064 / 3000") &&
       posted[218].include?("https://github.com/organizations/SECQUOIA/settings/billing") &&
       posted[218].include?("https://github.com/SECQUOIA/SECQUOIA.github.io/actions/runs/48497138969")
  abort "unexpected #218 clean-month status comment:\n#{posted[218]}"
end
unless posted[240].include?("previously recorded non-zero net billable usage in its alert history")
  abort "expected sticky-paid wording for round-tripped #240, got:\n#{posted[240]}"
end
unless posted[250].include?("$0") && posted[250].include?("closing automatically")
  abort "unexpected #250 auto-close comment:\n#{posted[250]}"
end
[251, 252].each do |num|
  unless posted[num].include?("could not be verified as a $0 quota-only alert")
    abort "expected fail-safe wording for ##{num}, got:\n#{posted[num]}"
  end
end

# 5. Idempotency on both leave-open (#218) and retry-after-failed-close (#250):
#    #218 posts 0 comments; #250 closes directly WITHOUT posting a second comment.
calls2, posted2, _out2 = run_reconcile_step(
  reconcile_step, env_defaults,
  open_pages: [[reconcile_page_1[0], reconcile_page_1[2]]],
  comments_by_issue: {
    218 => [{user: {login: "github-actions[bot]"}, body: posted[218]}],
    250 => [{user: {login: "github-actions[bot]"}, body: posted[250]}]
  }
)
unless posted2.empty? &&
       calls2.select { |argv| argv[0..1] == %w[issue comment] }.empty? &&
       calls2.select { |argv| argv[0..1] == %w[issue close] }.length == 1
  abort "expected 0 duplicate comments and 1 close retry for #250, got calls=#{calls2.inspect}"
end

# 6a. Steady state: empty open-issues list completes with zero issue mutations.
calls_empty, posted_empty, _out_empty = run_reconcile_step(
  reconcile_step, env_defaults,
  open_pages: [[]]
)
unless posted_empty.empty? && calls_empty.none? { |argv| argv[0] == "issue" }
  abort "expected zero issue mutations on empty open-issues list, got calls=#{calls_empty.inspect}"
end

# 6b. Per-issue error resilience: transient failure on #218 does NOT block closing #250, but still fails the step.
calls_err, posted_err, out_err = run_reconcile_step(
  reconcile_step, env_defaults,
  open_pages: [[reconcile_page_1[0], reconcile_page_1[2]]],
  fail_comment_for: 218,
  expect_failure: true
)
unless posted_err.keys == [250] &&
       calls_err.any? { |argv| argv[0..1] == %w[issue close] && argv.include?("250") } &&
       out_err.include?("::warning::Failed to post status update on issue #218")
  abort "expected #250 to still close when #218 comment fails, got calls=#{calls_err.inspect} out=#{out_err}"
end

puts "billing guard handles public/private Actions filtering, sticky paid alerts, paginated reconciliation/idempotency/resilience, and pages.yml push trust guards"
