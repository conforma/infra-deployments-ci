#!/usr/bin/env bash
# Copyright The Conforma Contributors
# SPDX-License-Identifier: Apache-2.0

# Run only on disposable feature files. The catalog directory must be new.
set -euo pipefail
manifest=${1:?Usage: bind-release-candidate.sh <images.json> <features-dir> <catalog-dir>}
features=$2 catalog=$3
scripts=$(dirname "$0")

# Validate the whole manifest (release-images.jq) and read the three refs
# acceptance needs: the finished bundle, the CLI and the release policy, all
# by digest. jq exits nonzero on any violation, so nothing below runs
# against an unvalidated file.
refs=$(jq -ers -L "$scripts" '
    include "release-images"; prepared_manifest |
    [pinned(bundle_repo), pinned("quay.io/conforma/cli"), pinned("quay.io/conforma/release-policy")] | @tsv
' "$manifest")
IFS=$'\t' read -r bundle cli policy <<< "$refs"

# The Golden scenarios fetch their images anonymously, and a private image
# does not fail them: the CLI records the fetch error and STRICT=false lets
# the scenario pass without validating anything. Refuse to run acceptance
# against images the runner cannot pull. If CI later gains credentials or a
# mirror for these images, give the same credentials to this check.
golden_images=$(grep -hoE '"containerImage": *"[^"]+"' "$features"/validate_golden{,_ta}.feature |
    sed 's/.*: *"//;s/"$//' | sort -u)
[[ -n $golden_images ]] || { echo 'ERROR: no containerImage refs found in the Golden features' >&2; exit 1; }
while IFS= read -r ref; do
    crane digest "$ref" >/dev/null ||
        { echo "ERROR: Acceptance cannot fetch $ref anonymously; the Golden scenarios would pass without validating it" >&2; exit 1; }
done <<< "$golden_images"

# A brand-new catalog directory proves this is the first bind of the run.
mkdir -- "$catalog"

# Extract the tasks and StepActions from the finished bundle by digest,
# never from a tag. These files are both the acceptance input and the catalog
# artifact, so they must come from exactly the bundle that was reviewed.
"$scripts/extract-bundle-resources.sh" "$bundle" "$catalog" task tasks
"$scripts/extract-bundle-resources.sh" "$bundle" "$catalog" stepaction stepactions

# Re-check the bundle contents against the manifest: the CLI actually
# embedded in the tasks and both POLICY_BUNDLE_DIGEST defaults must match,
# and the Git StepAction must already be pinned to a commit.
"$scripts/release-bundle-pins.sh" check "$catalog" "$cli" "$policy"

for file in "$features"/validate_golden{,_ta}.feature; do
    # Bind exactly two refs per file: the task bundle in the Background and
    # the release policy in each scenario. Anything unexpected fails the run
    # instead of producing a half-bound feature.
    awk -v bundle="$bundle" -v latest="\"${bundle%@*}:latest\"" -v policy="oci::$policy" '
        # The bundle line must sit in the Background (before any scenario)
        # and still carry the tracked :latest ref, so a foreign bundle or an
        # already-bound file is rejected.
        / using task bundle / {
            if (scenarios || $NF != latest || !sub(/"[^"]+"$/, "\"" bundle "\"")) exit 1
            bundles++
        }
        # At every scenario boundary, the previous scenario must have had
        # exactly one policy binding.
        /^  Scenario:/ { if (scenarios++ && policies != 1) exit 1; policies = 0 }
        # Policy lines only count inside a scenario and must still be the
        # tracked :latest release policy.
        /^[[:space:]]*"policy":/ {
            if (!scenarios || !sub(/\["oci::quay[.]io\/conforma\/release-policy:latest"\]/, "[\"" policy "\"]")) exit 1
            policies++
        }
        { print }
        # Totals for the whole file: one bundle, at least one scenario, and
        # exactly one policy binding in the final scenario (earlier ones
        # were checked at their boundaries).
        END { if (bundles != 1 || !scenarios || policies != 1) exit 1 }
    ' "$file" > "$file.bound" || { echo "Missing or unexpected release binding in $file" >&2; exit 1; }
    mv "$file.bound" "$file"
done
