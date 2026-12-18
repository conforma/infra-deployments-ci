#!/usr/bin/env bash
# Copyright The Conforma Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# SPDX-License-Identifier: Apache-2.0

# Compare a pinned candidate against :konflux. --dry-run never writes to
# Quay; only --stage pushes, and only under a retention tag.
# Usage: prepare-release.sh --stage <new-release-dir> | --dry-run [<preview-dir>]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

usage() {
    cat >&2 <<'EOF'
Usage: prepare-release.sh --stage <new-release-dir> | --dry-run [<preview-dir>]

--stage    Snapshot the candidate digests, pin and push the bundle to an
           rc- retention tag, then write images.json and changelog.md to
           the new directory.
--dry-run  Render the changelog and behavior report without writing to
           Quay. Writes preview files to <preview-dir>, or stdout without one.
EOF
    exit 1
}

# Two modes, named for their side effects: --dry-run never touches the
# registry; --stage pins the candidate and pushes the bundle. A bare
# invocation prints usage instead of guessing.
stage=false
case "${1:-}" in
    --stage)
        [[ $# == 2 && -n $2 ]] || usage
        stage=true
        RELEASE_DIR=$2
        ;;
    --dry-run)
        [[ $# -le 2 ]] || usage
        RELEASE_DIR=${2:--}
        ;;
    *)
        usage
        ;;
esac

TMPDIR_BASE=$(mktemp -d)
trap 'rm -rf "$TMPDIR_BASE"' EXIT
CANDIDATE_IMAGES_FILE="${TMPDIR_BASE}/images.json"
POLICY_BEHAVIOR_FILE="${TMPDIR_BASE}/policy-behavior.md"

# ---------------------------------------------------------------------------
# Images to include in the changelog
# ---------------------------------------------------------------------------

COMMIT_LOG_SOURCES=(
    # image_repo|github_org/repo
    "quay.io/conforma/release-policy|conforma/policy"
    "quay.io/conforma/cli|conforma/cli"
)

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# The image@digest for one repository, read from the snapshot manifest.
candidate_ref() {
    jq -er -L "$SCRIPT_DIR" --arg image "$1" 'include "release-images"; pinned($image)' "$CANDIDATE_IMAGES_FILE"
}

# get_revision extracts org.opencontainers.image.revision from an image ref.
# Handles both single manifests and multi-arch indexes (picks linux/amd64).
get_revision() {
    local image="$1"
    local manifest
    manifest=$(crane manifest "$image" 2>/dev/null)

    local media_type
    media_type=$(echo "$manifest" | jq -r '.mediaType // empty')

    if [[ "$media_type" == *"index"* ]] || [[ "$media_type" == *"list"* ]]; then
        local amd64_digest
        amd64_digest=$(echo "$manifest" | jq -r '
            .manifests[] |
            select(.platform.architecture == "amd64" and .platform.os == "linux") |
            .digest' | head -1)

        if [[ -z "$amd64_digest" ]]; then
            echo "ERROR: No linux/amd64 manifest found in index for $image" >&2
            return 1
        fi

        local repo="${image%:*}"
        repo="${repo%@*}"
        manifest=$(crane manifest "${repo}@${amd64_digest}" 2>/dev/null)
    fi

    local revision
    revision=$(echo "$manifest" | jq -r '.annotations["org.opencontainers.image.revision"] // empty')

    if [[ -z "$revision" ]]; then
        echo "ERROR: No revision annotation found for $image" >&2
        return 1
    fi

    echo "$revision"
}

# main_chain_commit maps a revision onto the default branch's first-parent
# chain. Image revisions can point at commits only reachable through a
# merge commit's second parent: policy bundles are tagged with the last
# commit that touched their source dirs, which for a PR merged with a merge
# commit is the PR branch head, not the merge on main. Using such a revision
# as a range endpoint slices through a PR's merge and hides it from the
# changelog, so walk each revision up to the merge commit that brought it
# into the main chain. A revision already on the chain, or not reachable
# from it at all, is returned as-is (resolved to a full SHA when possible).
main_chain_commit() {
    local clone_dir="$1" rev="$2"
    local full mapped parent
    full=$(git -C "$clone_dir" rev-parse --verify --quiet "${rev}^{commit}") || { echo "$rev"; return; }
    # First commit on the first-parent chain that contains $full.
    if ! mapped=$(git -C "$clone_dir" rev-list --first-parent --ancestry-path "${full}..HEAD" 2>/dev/null | tail -1); then
        echo "$full"
        return
    fi
    if [[ -z "$mapped" ]]; then
        # Not an ancestor of HEAD: keep the raw revision.
        echo "$full"
        return
    fi
    parent=$(git -C "$clone_dir" rev-parse --quiet --verify "${mapped}^")
    if [[ "$parent" == "$full" ]]; then
        echo "$full"   # already on the first-parent chain
    else
        echo "$mapped"  # branch commit; $mapped is the merge that brought it in
    fi
}

# get_merge_commits clones a repo and returns merge commits between two SHAs.
# Output: one line per merge commit in format "PR_NUMBER|COMMIT_SHA"
get_merge_commits() {
    local github_repo="$1"
    local from_sha="$2"
    local to_sha="$3"
    local clone_dir="${TMPDIR_BASE}/${github_repo##*/}"
    local from_main to_main

    echo "  cloning ${github_repo}..." >&2
    git clone --bare --filter=blob:none --quiet \
        "https://github.com/${github_repo}.git" "$clone_dir" 2>/dev/null

    from_main=$(main_chain_commit "$clone_dir" "$from_sha")
    to_main=$(main_chain_commit "$clone_dir" "$to_sha")
    if [[ "$from_main" != "$from_sha"* ]]; then
        echo "  $from_sha is off the main chain; using $from_main" >&2
    fi
    if [[ "$to_main" != "$to_sha"* ]]; then
        echo "  $to_sha is off the main chain; using $to_main" >&2
    fi

    git -C "$clone_dir" log --merges --oneline "${from_main}..${to_main}" 2>/dev/null | \
        while IFS= read -r line; do
            local pr_num
            pr_num=$(echo "$line" | grep -oE '#[0-9]+' | head -1 | tr -d '#')
            local sha
            sha=$(echo "$line" | awk '{print $1}')
            if [[ -n "$pr_num" ]]; then
                echo "${pr_num}|${sha}"
            fi
        done
}

# render_rule_diff runs policy-rule-diff and renders the result as markdown.
# Outputs nothing if there are no changes.
render_rule_diff() {
    local image="$1"
    local name="${image##*/}"

    echo "  diffing ${name}..." >&2
    # Compare the :konflux baseline against the pinned candidate digest.
    local diff_json
    diff_json=$(cd "${REPO_ROOT}/hack/policy-rule-diff" && go run . \
        -bundle -json \
        -doc-base-url "https://conforma.dev/docs/policy/packages" \
        "${image}:konflux" "$(candidate_ref "$image")" 2>/dev/null)

    local added removed
    added=$(echo "$diff_json" | jq '.added | length')
    removed=$(echo "$diff_json" | jq '.removed | length')

    echo ""
    echo "### ${name}"
    echo ""

    if [[ "$added" -eq 0 ]] && [[ "$removed" -eq 0 ]]; then
        echo "No rule changes."
        return
    fi

    if [[ "$added" -gt 0 ]]; then
        echo "#### Added (${added} rules)"
        echo ""
        echo "$diff_json" | jq -r '
            .added // [] | group_by(.kind) | .[] as $group |
            "**\($group[0].kind)**",
            "",
            ($group[] |
                (if (.doc_url // "") != "" then "- **[\(.title)](\(.doc_url))** — " else "- **\(.title)** — " end) +
                "\(.description)<br>Effective: \(.effective_on | if . == "" then "now" else .[0:10] end) · Collections: \(.collections | join(", "))"
            )'
    fi

    if [[ "$removed" -gt 0 ]]; then
        echo ""
        echo "#### Removed (${removed} rules)"
        echo ""
        echo "$diff_json" | jq -r '
            .removed // [] | group_by(.kind) | .[] as $group |
            "**\($group[0].kind)**",
            "",
            ($group[] |
                (if (.doc_url // "") != "" then "- **[\(.title)](\(.doc_url))** — " else "- **\(.title)** — " end) +
                "\(.description)<br>Collections: \(.collections | join(", "))"
            )'
    fi
}

# Resolve one tag to a digest and check its shape. Every candidate input
# enters the manifest through here, so a failed lookup or a malformed
# digest fails the run instead of writing a bad row.
resolve_digest() {
    local digest
    echo "  resolving $1..." >&2
    digest=$(crane digest "$1") || return 1
    [[ $digest =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "Invalid digest for $1: $digest" >&2; return 1; }
    echo "$digest"
}

# Snapshot step: resolve every :latest once, up front, into a private
# file. Every section below renders from this file, so a tag moving
# mid-run (the #261 defect) can no longer make the changelog disagree
# with images.json.
write_candidate_images() {
    local images_json image digest
    # Start from the destination allowlist in release-images.jq, then fill
    # in each digest from the registry.
    images_json=$(jq -n -L "$SCRIPT_DIR" 'include "release-images"; repositories')
    while IFS= read -r image; do
        digest=$(resolve_digest "${image}:latest")
        images_json=$(jq --arg img "$image" --arg dig "$digest" \
            '((.policy[], .components[]) | select(.image == $img)).digest = $dig' <<< "$images_json")
    done < <(jq -r '.policy[], .components[] | .image' <<< "$images_json")
    printf '%s\n' "$images_json" > "$1"
}

# Stage the finished bundle locally, before human review:
#   1. read the source refs and the selected CLI and policy from the
#      snapshot, all by digest;
#   2. extract the definitions and pin them (CLI image, policy default,
#      Git-resolved StepAction revision);
#   3. push the definitions under a unique retention tag, never :konflux;
#   4. read the finished digest back from the registry;
#   5. record that digest in the tekton-task row, keeping the source refs
#      under builtFrom for review.
stage_bundle() {
    local catalog="$TMPDIR_BASE/catalog" actions=quay.io/conforma/step-actions
    local repo tasks cli policy retention digest file
    local files=()
    # Source refs by digest: the task bundle and StepActions the snapshot
    # selected, plus the CLI and release policy rows.
    tasks=$(jq -er -L "$SCRIPT_DIR" 'include "release-images"; pinned(bundle_repo)' "$CANDIDATE_IMAGES_FILE")
    repo=${tasks%@*}
    actions="$actions@$(resolve_digest "$actions:snapshot")"
    cli=$(candidate_ref quay.io/conforma/cli)
    policy=$(candidate_ref quay.io/conforma/release-policy)
    # Extract the definitions from those exact digests...
    "$SCRIPT_DIR/extract-bundle-resources.sh" "$tasks" "$catalog" task tasks
    "$SCRIPT_DIR/extract-bundle-resources.sh" "$actions" "$catalog" stepaction stepactions
    # ...then pin the CLI, policy default and StepAction revision inside them.
    "$SCRIPT_DIR/release-bundle-pins.sh" prepare "$catalog" "$cli" "$policy"
    for file in "$catalog"/*/*/*/*.yaml; do files+=(-f "$file"); done
    # A unique release-candidate tag per attempt. Nothing sweeps these:
    # the orphan cleanup is stalled, so abandoned attempts accumulate, and
    # a revived cleanup should cover rc- tags and the legacy run- pile.
    # :konflux moves only in CI, after acceptance.
    retention="$repo:rc-$(date -u +%F)-$(openssl rand -hex 16)"
    tkn bundle push "$retention" "${files[@]}"
    # The registry, not tkn's output, is the authority on what was pushed.
    digest=$(resolve_digest "$retention")
    # Finish the manifest: the tekton-task row now names the finished
    # bundle, with builtFrom recording its pinned sources.
    jq --arg repo "$repo" --arg digest "$digest" --arg tasks "$tasks" --arg actions "$actions" '
        (.components[] | select(.image == $repo)) += {digest:$digest, builtFrom:{tasks:$tasks, stepActions:$actions}}' \
        "$CANDIDATE_IMAGES_FILE" > "$TMPDIR_BASE/final.json"
    mv "$TMPDIR_BASE/final.json" "$CANDIDATE_IMAGES_FILE"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

if $stage; then
    mkdir -p -- "$(dirname "$RELEASE_DIR")"
    # A release directory must be new, so a retry can never silently
    # replace an earlier candidate that is already under review.
    mkdir -- "$RELEASE_DIR"
elif [[ $RELEASE_DIR != - ]]; then
    mkdir -p -- "$RELEASE_DIR"
    # Previews may reuse a directory but never replace an existing manifest.
    [[ ! -e $RELEASE_DIR/images.json ]] || { echo "Refusing to overwrite $RELEASE_DIR/images.json" >&2; exit 1; }
fi
write_candidate_images "$CANDIDATE_IMAGES_FILE"
# Stage before publishing: if the push or any pin fails here, images.json
# is never copied into the release directory, so nothing is left to submit.
if $stage; then stage_bundle >&2; fi
if [[ $RELEASE_DIR != - ]]; then
    cp "$CANDIDATE_IMAGES_FILE" "$RELEASE_DIR/images.json"
    exec 1>"$RELEASE_DIR/changelog.md"
fi
echo "Generating changelog..." >&2

# --- Section 1: Image digests (read from the snapshot, never re-resolved) ---

echo "# Konflux Policy Release"
if ! $stage; then echo '> Preview only. No release bundle was staged.'; fi
echo ""
echo "> Conforma policy update for Red Hat's Konflux deployment."
echo ""
echo "## Images"
echo ""

jq -r '.policy[], .components[] | "- **\(.image | split("/") | last)** — `\(.digest)`"' "$CANDIDATE_IMAGES_FILE"

# --- Section 2: Commit logs ---

echo ""
echo "## Changes Since Last Release"

for entry in "${COMMIT_LOG_SOURCES[@]}"; do
    IFS='|' read -r image_repo github_repo <<< "$entry"

    echo "" >&2
    echo "Processing ${github_repo}..." >&2

    echo "  fetching revisions..." >&2
    # Baseline from :konflux; candidate side from the snapshot digest.
    konflux_rev=$(get_revision "${image_repo}:konflux")
    latest_rev=$(get_revision "$(candidate_ref "$image_repo")")

    echo "  konflux: ${konflux_rev}" >&2
    echo "  latest:  ${latest_rev}" >&2

    echo ""
    echo "### [${github_repo}](https://github.com/${github_repo})"
    echo ""
    echo "Source commits: [\`${konflux_rev:0:8}..${latest_rev:0:8}\`](https://github.com/${github_repo}/compare/${konflux_rev:0:8}...${latest_rev:0:8})"
    echo ""

    if [[ "$konflux_rev" == "$latest_rev" ]]; then
        echo "No changes."
        continue
    fi

    merge_commits=$(get_merge_commits "$github_repo" "$konflux_rev" "$latest_rev")

    if [[ -z "$merge_commits" ]]; then
        echo "No merge commits."
        continue
    fi

    echo "$merge_commits" | while IFS='|' read -r pr_num sha; do
        title=$(gh pr view "$pr_num" --repo "$github_repo" --json title -q .title 2>/dev/null || echo "(title unavailable)")
        echo "- [#${pr_num}](https://github.com/${github_repo}/pull/${pr_num}) — ${title}"
    done
done

# --- Section 3: Policy rule diff ---

echo "" >&2
echo "Running policy rule diffs..." >&2

echo ""
echo "## Policy Rule Changes"

# Render release-policy first (primary focus)
render_rule_diff quay.io/conforma/release-policy

echo ""
echo "<details>"
echo "<summary>Task and build policy changes</summary>"
echo ""
while IFS= read -r image; do
    render_rule_diff "$image"
done < <(jq -r '.policy[].image | select(. != "quay.io/conforma/release-policy")' "$CANDIDATE_IMAGES_FILE")
echo ""
echo "</details>"
echo ""

echo "" >&2
echo "Comparing policy behavior..." >&2
# The comparison reads the same snapshot manifest. If it fails, the release
# files stay on disk for diagnosis; the docs warn not to submit them as-is.
if ! "${SCRIPT_DIR}/policy-behavior/compare-policy-behavior.sh" \
    --report "$POLICY_BEHAVIOR_FILE" \
    "$CANDIDATE_IMAGES_FILE" > /dev/null; then
    echo "ERROR: Policy behavior comparison failed" >&2
    exit 1
fi
cat "$POLICY_BEHAVIOR_FILE"

if [[ "$RELEASE_DIR" != "-" ]]; then
    label=Preview
    if $stage; then label=Release; fi
    echo "$label written to ${RELEASE_DIR}/" >&2
fi
echo "Done." >&2
