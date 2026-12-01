#!/usr/bin/env bash
# Copyright The Conforma Contributors
# SPDX-License-Identifier: Apache-2.0

# Promote from the same commit and manifest checked by acceptance.
set -euo pipefail
manifest=${1:?Usage: tag-release-images.sh <images.json> <run-tag> <run-bundle>}
# Validate the whole manifest before yielding a single row. Acceptance
# already validated this file at the same immutable commit; re-running the
# same checks here keeps the write job safe even if that coupling is ever
# loosened.
jq -rs -L "$(dirname "$0")" --argjson tag "$2" --argjson bundle "$3" '
    include "release-images"; prepared_manifest | rows |
    # The bundle row follows the run_tekton_task_bundle switch; every other
    # row (policies, mirrors, CLI) follows run_tag.
    select(if .image == bundle_repo then $bundle else $tag end) |
    # One copy per destination: the primary repository plus each mirror.
    . as $row | (.image, .mirrors[]?) as $dest | ["\($row.image)@\($row.digest)", "\($dest):konflux"] | @tsv
' "$manifest" | while IFS=$'\t' read -r src dest; do
    echo "Promoting $src to $dest"
    # Copy by digest only. --all --preserve-digests keeps multi-arch
    # manifests and their digests byte-identical, and skopeo fails rather
    # than accept a converted digest.
    skopeo copy --all --preserve-digests "docker://$src" "docker://$dest"
done
