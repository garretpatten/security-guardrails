#!/usr/bin/env bash
# Exit-code classification for the TruffleHog scan step of the
# security-guardrails reusable workflow. Sourced by workflow steps
# via SG_SCRIPTS; not a standalone script.
#
# TruffleHog --fail exits 183 when results match the --results
# filter (verified secrets); any other non-zero code is an
# infrastructure failure. Both fail the step with ::error:: — only
# exit code zero passes.
set -euo pipefail

sg_classify_trufflehog_rc() {
	local rc="${1:?usage: sg_classify_trufflehog_rc <rc>}"
	if [[ "${rc}" -eq 183 ]]; then
		echo '::error::TruffleHog found verified secret(s). Rotate the' \
			'exposed credentials immediately; findings are detailed in' \
			'the trufflehog-results-sarif artifact.'
		return 1
	fi
	if [[ "${rc}" -ne 0 ]]; then
		echo "::error::TruffleHog scan failed with exit code ${rc}."
		return 1
	fi
	echo 'TruffleHog found no verified secrets.'
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	echo 'sg-classify-trufflehog-rc.sh is a sourced workflow helper,' \
		'not a standalone script. Source it from a workflow step and' \
		'call sg_classify_trufflehog_rc <rc>.' >&2
	exit 2
fi
