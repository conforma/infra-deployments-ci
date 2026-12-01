#!/usr/bin/env bash
# Copyright The Conforma Contributors
# SPDX-License-Identifier: Apache-2.0

# Prepare extracted definitions locally, or check them read-only after pulling
# the finished bundle in CI. Both paths enforce the same pins.
set -euo pipefail
mode=${1:?Usage: release-bundle-pins.sh prepare|check <catalog-dir> <cli-ref> <policy-ref>}
catalog=$2
export CLI_REF=$3
policy=$4
die() { echo "ERROR: $*" >&2; exit 1; }

# Every image field in a YAML file whose repository is exactly the CLI
# repository. The ([:@]|$) boundary stops after the repository name, so
# lookalikes such as quay.io/conforma/cli-helper are left alone.
cli_images='.. | select(has("image")) | .image | select(test("^quay[.]io/conforma/cli([:@]|$)"))'

case $mode in
    # prepare rewrites the pins locally; check only verifies them, so CI
    # never edits bundle contents.
    prepare) "$(dirname "$0")/update-policy-digest.sh" "$catalog/tasks" "$policy" ;;
    check) ;;
    *) die "Unknown mode: $mode" ;;
esac

# Pin 1: the CLI image. Prepare rewrites every CLI image to the selected
# digest, including ones already pinned to a different digest; both modes
# then verify that no other CLI ref is in play.
for file in "$catalog"/*/*/*/*.yaml; do
    if [[ $mode == prepare ]]; then
        yq -i "($cli_images) = strenv(CLI_REF)" "$file"
    fi
    wrong=$(yq "$cli_images | select(. != strenv(CLI_REF))" "$file")
    [[ -z $wrong ]] || die "$file uses $wrong instead of $CLI_REF"
done

# Pin 2: both verify tasks must run their validate step with the selected
# CLI and must default POLICY_BUNDLE_DIGEST to the selected release policy.
for name in verify-enterprise-contract verify-conforma-konflux-ta; do
    for file in "$catalog/tasks/$name"/*/"$name.yaml"; do
        [[ $(yq '.spec.steps[] | select(.name == "validate") | .image' "$file") == "$CLI_REF" ]] || die "Wrong or missing validate CLI in $file"
        [[ $(yq '.spec.params[] | select(.name == "POLICY_BUNDLE_DIGEST") | .default' "$file") == "${policy#*@}" ]] || die "Wrong or missing policy default in $file"
    done
done

# Pin 3: the trusted-artifact StepAction is pulled over Git, so its resolver
# must point at one commit.
params='.spec.steps[] | select(.name == "create-trusted-artifact" and .ref.resolver == "git") | .ref.params[]'
revision_field="$params | select(.name == \"revision\") | .value"
for file in "$catalog/tasks/verify-conforma-konflux-ta"/*/*.yaml; do
    # Only the known release-service-catalog repository may be resolved.
    url=$(yq "$params | select(.name == \"url\") | .value" "$file")
    [[ $url == https://github.com/konflux-ci/release-service-catalog ]] || die "Unexpected create-trusted-artifact repository in $file"
    if ! revision=$(yq -e "$revision_field" "$file") || [[ -z $revision ]]; then
        die "Missing create-trusted-artifact revision in $file"
    fi
    # Already pinned to a full commit: nothing to do.
    if [[ $revision =~ ^[0-9a-f]{40}$ ]]; then continue; fi
    # CI must never resolve a moving ref; only local preparation may.
    [[ $mode == prepare ]] || die "Unpinned create-trusted-artifact in $file"
    # Resolve the branch to exactly one commit, now, and write it back.
    ref="refs/heads/${revision#refs/heads/}"
    if ! commit=$(git ls-remote --exit-code "$url" "$ref" | awk -v ref="$ref" '$2 == ref {print $1}') || [[ ! $commit =~ ^[0-9a-f]{40}$ ]]; then
        die "Cannot resolve create-trusted-artifact revision $revision in $file"
    fi
    COMMIT=$commit yq -i "($revision_field) = strenv(COMMIT)" "$file"
done
