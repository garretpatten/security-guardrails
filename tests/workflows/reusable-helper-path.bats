#!/usr/bin/env bats
# The reusable workflow must load sg-*.sh helpers from its own
# repository checkout at job.workflow_sha, never from the caller's
# tree, and every referenced script must exist in this repository
# (ported from quality-checks' reusable-helper-path.bats).

setup() {
	load ../helpers/setup
	common_setup
	SG_WF="${REPO_ROOT}/.github/workflows/security-guardrails.yaml"
	export SG_WF
}

teardown() {
	common_teardown
}

@test "reusable workflow does not source sg helpers from the caller tree" {
	# Comments may mention the canonical repo path; run: bodies must not.
	run grep -nE \
		'^[[:space:]]+(source[[:space:]]+|\.[[:space:]])+\.github/scripts/sg-|^[[:space:]]+\.github/scripts/sg-' \
		"${SG_WF}"
	assert_failure
	assert_output ""
}

@test "reusable workflow does not use the empty github.job_workflow_sha context" {
	run grep -n 'github.job_workflow_sha' "${SG_WF}"
	assert_failure
	assert_output ""
}

@test "every sg script referenced by the reusable workflow exists" {
	local refs
	refs="$(grep -oE '\$\{SG_SCRIPTS\}/sg-[A-Za-z0-9._-]+\.sh' "${SG_WF}" |
		sed 's|.*}/||' | sort -u)"
	assert_not_equal "${refs}" ""
	local name
	while IFS= read -r name; do
		assert_file_exists "${REPO_ROOT}/.github/scripts/${name}"
	done <<<"${refs}"
}

@test "jobs that use helpers check out tooling at job.workflow_sha" {
	run python3 - "${SG_WF}" <<'PY'
import re
import sys
from pathlib import Path

required = {
    "repository: ${{ job.workflow_repository }}",
    "ref: ${{ job.workflow_sha }}",
    "path: .sg-tooling",
    "persist-credentials: false",
    "sparse-checkout: .github/scripts",
}
checkout_sha = "3d3c42e5aac5ba805825da76410c181273ba90b1"
errors = []

path = sys.argv[1]
text = Path(path).read_text()
m = re.search(r"^jobs:\n", text, re.M)
if not m:
    errors.append(f"{path}: no jobs: key")
else:
    body = text[m.end():]
    job_iter = list(re.finditer(r"^  ([A-Za-z0-9_-]+):\n", body, re.M))
    for i, match in enumerate(job_iter):
        name = match.group(1)
        start = match.start()
        end = job_iter[i + 1].start() if i + 1 < len(job_iter) else len(body)
        block = body[start:end]
        uses_helpers = "SG_SCRIPTS" in block and (
            'source "${SG_SCRIPTS}/' in block
        )
        if not uses_helpers:
            continue
        if "Checkout security-guardrails tooling" not in block:
            errors.append(f"{path} job {name}: missing tooling checkout")
            continue
        if f"uses: actions/checkout@{checkout_sha}" not in block:
            errors.append(f"{path} job {name}: tooling checkout SHA mismatch")
        for item in required:
            if item not in block:
                errors.append(f"{path} job {name}: missing `{item}`")
        caller = block.find("- name: 'Checkout code'")
        tooling = block.find("- name: 'Checkout security-guardrails tooling'")
        first_use = block.find('source "${SG_SCRIPTS}/')
        if caller < 0 or tooling < 0 or first_use < 0:
            errors.append(f"{path} job {name}: missing checkout or helper use")
        elif not (caller < tooling < first_use):
            errors.append(
                f"{path} job {name}: expected caller checkout, then "
                "tooling, then source"
            )

if errors:
    print("\n".join(errors))
    sys.exit(1)
print("ok")
PY
	assert_success
	assert_output "ok"
}

@test "reusable workflow keeps contents: read and does not raise permissions" {
	run grep -nE '^permissions:' "${SG_WF}"
	assert_success
	run awk '
		BEGIN { take=0; bad=0 }
		$0 == "permissions:" {
			take=1
			next
		}
		take && $0 ~ /^  [A-Za-z0-9_-]+:/ {
			print $0
			if ($0 != "  contents: read") {
				bad=1
			}
		}
		take && ($0 == "" || $0 ~ /^[^ ]/) { take=0 }
		END { exit bad+0 }
	' "${SG_WF}"
	assert_success
	assert_output "  contents: read"
}

@test "sg helpers refuse direct execution (sourced-only contract)" {
	local script
	for script in "${REPO_ROOT}"/.github/scripts/sg-*.sh; do
		run bash "${script}"
		assert_failure
		assert_output --partial 'sourced workflow helper'
	done
}
