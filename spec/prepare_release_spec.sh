Describe "prepare-release.sh"
  SCRIPT="./hack/prepare-release.sh"

  setup() {
    setup_tmpdir
    export CONTAINER_ENGINE="mock-container"
    export MOCK_CONTAINER_MODE=""
    export MOCK_BIN
    export GO_LOG="${TMPDIR}/go.log" CRANE_LOG="${TMPDIR}/crane.log"
    # The mismatch story from release #261: the source task embeds CLI A;
    # prep selects CLI B; cli:latest later moves to C. F is the finished
    # bundle staged from source bundles S (tasks) and T (StepActions); SHA is
    # the commit the Git-resolved StepAction must be pinned to.
    B=$(printf 'sha256:%064x' 11) C=$(printf 'sha256:%064x' 12) P=$(printf 'sha256:%064x' 9)
    A=$(printf 'sha256:%064x' 10) F=$(printf 'sha256:%064x' 15)
    S=$(printf 'sha256:%064x' 1) T=$(printf 'sha256:%064x' 2) SHA=$(printf '%040d' 4)
    task_policy=$(printf 'sha256:%064x' 5) build_policy=$(printf 'sha256:%064x' 6)
    export A B C F P S T SHA task_policy build_policy REG="${TMPDIR}/registry"
    cli=quay.io/conforma/cli bundle=quay.io/conforma/tekton-task actions=quay.io/conforma/step-actions
    release="${TMPDIR}/release"

    # crane double. digest: cli:latest answers B on the first lookup and C
    # afterwards (the moving tag); rc-* tags answer from the recorded push;
    # digest refs answer with their own digest. manifest: serves the raw or
    # pushed YAML as bundle layers. blob: tars up the matching file.
    cat > "${MOCK_BIN}/crane" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
echo "$*" >> "$CRANE_LOG"
case "${1:-}" in
  digest)
    if [[ -n ${MOCK_GOLDEN_RPM_INACCESSIBLE:-} ]]; then
      case "$2" in
        *golden-rpm*) echo 'simulated inaccessible image' >&2; exit 1 ;;
      esac
    fi
    if [[ $2 == quay.io/conforma/cli:latest ]]; then
      if [[ $(grep -Fxc "$*" "$CRANE_LOG") == 1 ]]; then echo "$B"; else echo "$C"; fi
    else
      case "$2" in
        */release-policy:konflux) printf 'sha256:%064x\n' 0 ;;
        */task-policy:latest) echo "$task_policy" ;;
        */build-task-policy:latest) echo "$build_policy" ;;
        */tekton-task:latest) echo "$S" ;;
        */step-actions:snapshot) echo "$T" ;;
        */tekton-task:rc-*)
          [[ $2 == "$(cat "$REG/tag")" ]]
          digest=${RETENTION_DIGEST-$F}
          [[ -n $digest ]] || { echo 'retention digest unavailable' >&2; exit 1; }
          echo "$digest" ;;
        *@sha256:*) echo "${2#*@}" ;;
        *) echo "$P" ;;
      esac
    fi
    ;;
  manifest)
    case "$2" in
      quay.io/conforma/tekton-task@"$S") files=("$REG/raw"/verify*.yaml) ;;
      quay.io/conforma/step-actions@"$T") files=("$REG/raw/attest.yaml") ;;
      quay.io/conforma/tekton-task@"$F") files=("$REG/pushed"/*.yaml) ;;
      *) if [[ -f "$REG/revs/$2" ]]; then
           jq -cn --arg r "$(cat "$REG/revs/$2")" '{annotations:{"org.opencontainers.image.revision":$r}}'
         else
           echo '{"annotations":{"org.opencontainers.image.revision":"1111111111111111111111111111111111111111"}}'
         fi
         exit ;;
    esac
    for file in "${files[@]}"; do
      yq -o=json '.' "$file" | jq -c --arg blob "${file#"$REG/"}" '{digest:$blob, annotations:{
        "dev.tekton.image.kind": (.kind | ascii_downcase), "dev.tekton.image.name": .metadata.name}}'
    done | jq -s '{layers:.}'
    ;;
  blob)
    blob=${2#*@}; tar -czf - -C "$REG/${blob%/*}" "${blob##*/}"
    ;;
  *)
    echo "unexpected crane command: $*" >&2
    exit 1
    ;;
esac
EOF
    chmod +x "${MOCK_BIN}/crane"

    cat > "${MOCK_BIN}/git" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ $1 == ls-remote && ${*: -2} == 'https://github.com/konflux-ci/release-service-catalog refs/heads/development' ]]; then
  printf '%s\trefs/heads/development\n' "$SHA"
elif [[ $1 == clone && ${*: -2} == 'https://github.com/conforma/policy.git '* && -n "${POLICY_FIXTURE:-}" ]]; then
  exec /usr/bin/git clone --bare --quiet "${POLICY_FIXTURE}" "${*: -1}"
elif [[ $1 == -C ]]; then
  exec /usr/bin/git "$@"
else
  echo "unexpected git command: $*" >&2
  exit 1
fi
EOF
    chmod +x "${MOCK_BIN}/git"

    cat > "${MOCK_BIN}/go" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == "run" ]]; then
  printf '%s\n' "$*" >> "$GO_LOG"
  echo '{"added":[],"removed":[]}'
else
  echo "unexpected go command: $*" >&2
  exit 1
fi
EOF
    chmod +x "${MOCK_BIN}/go"

    cat > "${MOCK_BIN}/mock-container" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${MOCK_CONTAINER_MODE:-}" == "fail" ]]; then
  echo "simulated image pull failure" >&2
  exit 17
fi
echo '{"components":[{"violations":[],"warnings":[]}]}'
EOF
    chmod +x "${MOCK_BIN}/mock-container"
    # A preview must never reach an installed registry writer. These
    # fail-loud doubles act as a tripwire: any write attempt fails the test
    # and leaves a write-attempted marker behind.
    for writer in tkn skopeo; do
      printf '#!/usr/bin/env bash\ntouch "$MOCK_BIN/write-attempted"\necho "unexpected registry write: $0 $*" >&2\nexit 1\n' > "$MOCK_BIN/$writer"
      chmod +x "$MOCK_BIN/$writer"
    done
    export PATH="${MOCK_BIN}:${PATH}"
  }

  cleanup() {
    cleanup_tmpdir
  }

  Before "setup"
  After "cleanup"

  It "keeps the first candidate even when cli:latest moves during rendering"
    When run script "$SCRIPT" --dry-run "${TMPDIR}/release"
    The status should be success
    The path "${TMPDIR}/release/images.json" should be file
    The path "${TMPDIR}/release/changelog.md" should be file
    The contents of file "${TMPDIR}/release/images.json" should include "$B"
    The contents of file "${TMPDIR}/release/changelog.md" should include "**cli** — \`$B\`"
    The contents of file "${TMPDIR}/release/changelog.md" should include "Candidate CLI: \`quay.io/conforma/cli@$B\`"
    The contents of file "$CRANE_LOG" should include "manifest quay.io/conforma/cli@$B"
    The contents of file "$CRANE_LOG" should include "manifest quay.io/conforma/release-policy@$P"
    for row in release-policy=$P task-policy=$task_policy build-task-policy=$build_policy; do
      repo=quay.io/conforma/${row%%=*}
      The contents of file "$GO_LOG" should include "$repo:konflux $repo@${row#*=}"
    done
    The stderr should include "Preview written to"
  End

  It "renders a registry-read-only preview to stdout"
    When run script "$SCRIPT" --dry-run
    The status should be success
    The output should include "Preview only"
    The output should include "Candidate CLI: \`quay.io/conforma/cli@$B\`"
    The stderr should include "Done."
  End

  It "maps off-main revisions onto first-parent merge commits"
    # Policy bundle revisions are tagged with the last commit that touched
    # the bundle sources: for a PR merged with a merge commit that is the
    # PR branch head, not the merge on main. Ranging over the raw revisions
    # (release #292's policy#1976) hides the PR; the mapped range lists it.
    FIX="${TMPDIR}/policy-fixture"
    /usr/bin/git init -q "$FIX"
    /usr/bin/git -C "$FIX" symbolic-ref HEAD refs/heads/main
    gitcfg=(-c user.name=spec -c user.email=spec@test)
    /usr/bin/git -C "$FIX" "${gitcfg[@]}" commit -q --allow-empty -m "root of main"
    base=$(/usr/bin/git -C "$FIX" rev-parse HEAD)
    /usr/bin/git -C "$FIX" checkout -q -b pr-one
    /usr/bin/git -C "$FIX" "${gitcfg[@]}" commit -q --allow-empty -m "content of PR 1"
    one=$(/usr/bin/git -C "$FIX" rev-parse HEAD)
    /usr/bin/git -C "$FIX" checkout -q main
    /usr/bin/git -C "$FIX" "${gitcfg[@]}" merge -q --no-ff -m "Merge pull request #1 from someone/pr-one" pr-one
    /usr/bin/git -C "$FIX" checkout -q -b pr-two
    /usr/bin/git -C "$FIX" "${gitcfg[@]}" commit -q --allow-empty -m "content of PR 2"
    two=$(/usr/bin/git -C "$FIX" rev-parse HEAD)
    /usr/bin/git -C "$FIX" checkout -q main
    /usr/bin/git -C "$FIX" "${gitcfg[@]}" merge -q --no-ff -m "Merge pull request #2 from someone/pr-two" pr-two
    export POLICY_FIXTURE="$FIX"

    mkdir -p "$REG/revs/quay.io/conforma"
    printf '%s\n' "$base" > "$REG/revs/quay.io/conforma/release-policy:konflux"
    printf '%s\n' "$one" > "$REG/revs/quay.io/conforma/release-policy@$P"

    printf '#!/usr/bin/env bash\necho "PR $3"\n' > "${MOCK_BIN}/gh"
    chmod +x "${MOCK_BIN}/gh"

    When run script "$SCRIPT" --dry-run "${TMPDIR}/release"
    The status should be success
    The contents of file "${TMPDIR}/release/changelog.md" should include "[#1](https://github.com/conforma/policy/pull/1) — PR 1"
    The contents of file "${TMPDIR}/release/changelog.md" should not include "pull/2"
    The stderr should include "is off the main chain"
  End

  It "prints usage when run without a mode"
    When run script "$SCRIPT"
    The status should be failure
    The stderr should include "Usage: prepare-release.sh"
    The path "$CRANE_LOG" should not be exist
  End

  It "requires a new directory with --stage"
    When run script "$SCRIPT" --stage
    The status should be failure
    The stderr should include "Usage: prepare-release.sh"
    The path "$CRANE_LOG" should not be exist
  End

  It "rejects extra output paths"
    When run script "$SCRIPT" --dry-run "$release" "$TMPDIR/extra"
    The status should be failure
    The stderr should include "Usage: prepare-release.sh"
    The path "$release" should not be exist
  End

  It "does not overwrite a release manifest with a preview"
    mkdir "$release"
    printf original > "$release/images.json"
    When run script "$SCRIPT" --dry-run "$release"
    The status should be failure
    The stderr should include "Refusing to overwrite $release/images.json"
    The contents of file "$release/images.json" should equal original
  End

  It "rejects an unknown bundle pin mode"
    When run script ./hack/release-bundle-pins.sh unknown "$TMPDIR/catalog" "$cli@$B" "quay.io/conforma/release-policy@$P"
    The status should be failure
    The stderr should include 'Unknown mode: unknown'
  End

  Describe "local preparation"
    # Source bundles in $REG/raw: both verify tasks embed CLI A, the ta task
    # resolves its StepAction from the development branch, and the StepAction
    # itself floats on cli:latest. $REG/pushed collects what tkn received.
    setup_bundle() {
      mkdir -p "$REG/raw" "$REG/pushed"
      for name in verify-enterprise-contract verify-conforma-konflux-ta; do
        cat > "$REG/raw/$name.yaml" <<EOF
kind: Task
metadata: {name: $name, labels: {app.kubernetes.io/version: '0.1'}}
spec:
  params: [{name: POLICY_BUNDLE_DIGEST, default: ''}]
  steps:
    - {name: validate, image: '$cli@$A'}
    - {name: other, image: '$cli-helper:latest'}
EOF
      done
      cat >> "$REG/raw/verify-conforma-konflux-ta.yaml" <<'EOF'
    - name: create-trusted-artifact
      params: [{name: revision, value: keep-this-param}]
      ref:
        resolver: git
        params:
          - {name: url, value: https://github.com/konflux-ci/release-service-catalog}
          - {name: revision, value: development}
EOF
      cat > "$REG/raw/attest.yaml" <<EOF
kind: StepAction
metadata: {name: attest, labels: {app.kubernetes.io/version: '0.1'}}
spec: {image: '$cli:latest'}
EOF
      # tkn double: records the retention tag and copies the exact files it
      # was handed, so tests assert on what was actually bundled.
      cat > "$MOCK_BIN/tkn" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == bundle && $2 == push && $3 == quay.io/conforma/tekton-task:rc-?* ]]
[[ -z ${FAIL_PUSH:-} ]]
echo "$3" > "$REG/tag"
shift 3
while (($#)); do [[ $1 == -f ]]; cp "$2" "$REG/pushed/"; shift 2; done
EOF
      chmod +x "$MOCK_BIN/tkn"
    }
    Before "setup_bundle"

    It "stages CLI B rather than source CLI A, then renders final bundle F"
      When run script "$SCRIPT" --stage "$release"
      The status should be success
      The stderr should include "Done."
      for name in verify-enterprise-contract verify-conforma-konflux-ta; do
        The contents of file "$REG/pushed/$name.yaml" should include "$cli@$B"
        The contents of file "$REG/pushed/$name.yaml" should include "$P"
        The contents of file "$REG/pushed/$name.yaml" should include "$cli-helper:latest"
      done
      The contents of file "$REG/pushed/attest.yaml" should include "$cli@$B"
      The contents of file "$REG/pushed/verify-conforma-konflux-ta.yaml" should include "$SHA"
      The contents of file "$REG/pushed/verify-conforma-konflux-ta.yaml" should include "keep-this-param"
      The contents of file "$REG/pushed/verify-conforma-konflux-ta.yaml" should not include "development"
      The contents of file "$release/images.json" should include "$bundle@$S"
      The contents of file "$release/images.json" should include "$actions@$T"
      The contents of file "$release/changelog.md" should include "**tekton-task** — \`$F\`"
      The contents of file "$release/changelog.md" should include "Candidate CLI: \`$cli@$B\`"
    End

    Describe "the reviewed candidate after cli:latest moves to C"
      # Prepare the candidate once, then let cli:latest move to C before CI
      # binds it: the review-time drift scenario from #261.
      setup_review() {
        "$SCRIPT" --stage "$release" 2>"$TMPDIR/prep.log" || { cat "$TMPDIR/prep.log" >&2; return 1; }
        manifest="$release/images.json" catalog="$TMPDIR/catalog"
        cp -r features "$TMPDIR/features"
        [[ $(crane digest "$cli:latest") == "$C" ]]
      }
      Before "setup_review"

      bind() { ./hack/bind-release-candidate.sh "$manifest" "$TMPDIR/features" "$catalog"; }
      check_binding() {
        bind || return
        for file in features/validate_golden{,_ta}.feature; do
          local bound="$TMPDIR/$file"
          grep -Fq "using task bundle \"$bundle@$F\"" "$bound" || return 1
          [[ $(grep -Fc "\"policy\": [\"oci::quay.io/conforma/release-policy@$P\"]" "$bound") == 2 ]] || return 1
          # Undo only the expected edits: everything else must match byte for byte.
          diff -u "$file" <(sed -e "s|$bundle@$F|$bundle:latest|g" -e "s|release-policy@$P|release-policy:latest|g" "$bound") || return
        done
        for file in "$REG/pushed"/*.yaml; do
          diff -u <(yq -P '.' "$file") "$catalog"/*/*/*/"${file##*/}" || return
        done
      }

      It "binds only F and the release policy and extracts the catalog from F"
        When run check_binding
        The status should be success
        The output should include "Extracted"
        The contents of file "$CRANE_LOG" should include "manifest $bundle@$F"
      End

      It "rejects the same F when only the manifest CLI changes to C"
        jq --arg c "$C" '(.components[] | select(.image == "quay.io/conforma/cli").digest) = $c' "$manifest" > "$release/edited"
        mv "$release/edited" "$manifest"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "$cli@$B"
      End

      It "rejects a historical source-bundle row before extraction"
        jq 'del(.components[].builtFrom)' "$manifest" > "$release/old"
        manifest="$release/old"
        When run bind
        The status should be failure
        The stderr should include "manifest"
        The path "$catalog/tasks" should not be exist
      End

      # Break the manifest a different way on each pass; both consumers
      # (binding and promotion) must reject it before any write.
      invalid_destinations() {
        local original=$manifest
        manifest="$release/edited"
        for edit in '.components += [.components[0]]' '.policy[0].mirrors = ["other/repo"]' \
          '.policy[0].digest = "sha256:abcd"' '(.components[].builtFrom? | objects).stepActions = "floating"'; do
          jq "$edit" "$original" > "$manifest" || return
          if bind; then return 1; fi
          if ./hack/tag-release-images.sh "$manifest" true true; then return 1; fi
          [[ ! -e $catalog ]] || return 1
        done
      }
      It "rejects invalid manifests before extraction or the first registry copy"
        When run invalid_destinations
        The status should be success
        The stderr should include "manifest"
        The path "$MOCK_BIN/write-attempted" should not be exist
      End

      It "rejects an empty policy default in either verify task"
        yq -i '.spec.params[0].default = ""' "$REG/pushed/verify-conforma-konflux-ta.yaml"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "policy default"
      End

      It "rejects an unpinned Git StepAction rather than resolving it again in CI"
        yq -i '(.spec.steps[].ref.params[]? | select(.name == "revision").value) = "development"' "$REG/pushed/verify-conforma-konflux-ta.yaml"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "Unpinned create-trusted-artifact"
      End

      It "refuses acceptance when a Golden image is unreachable"
        export MOCK_GOLDEN_RPM_INACCESSIBLE=1
        When run bind
        The status should be failure
        The stderr should include "Acceptance cannot fetch"
        The stderr should include "golden-rpm/golden-rpm:latest"
        The path "$catalog" should not be exist
      End

      Describe "missing StepAction revisions"
        # The revision param can be deleted, null or empty; all must fail
        # with the task file named.
        Parameters:value absent null empty
        It "names the task file when the revision is $1"
          param='.spec.steps[].ref.params[]? | select(.name == "revision")'
          case $1 in
            absent) change="del($param)" ;;
            null)   change="($param.value) = null" ;;
            empty)  change="($param.value) = \"\"" ;;
          esac
          ta=verify-conforma-konflux-ta.yaml
          yq -i "$change" "$REG/pushed/$ta"
          When run bind
          The status should be failure
          The output should include "Extracted"
          The stderr should include "Missing create-trusted-artifact revision in $catalog/tasks/verify-conforma-konflux-ta/0.1/$ta"
        End
      End

      # All four dispatch combinations, compared as exact skopeo argument
      # strings; then a failing copy must stop after exactly one line.
      check_promotions() {
        export COPIES="$TMPDIR/copies"
        printf '#!/usr/bin/env bash\necho "$*" >> "$COPIES"\n[[ -z ${FAIL_COPY:-} ]]\n' > "$MOCK_BIN/skopeo"
        chmod +x "$MOCK_BIN/skopeo"
        local primary=quay.io/conforma mirror=quay.io/enterprise-contract tag task
        for tag in true false; do
          for task in true false; do
            : > "$COPIES"
            ./hack/tag-release-images.sh "$manifest" "$tag" "$task" || return
            {
              if $tag; then
                expected_copy "$primary/release-policy@$P" "$primary/release-policy" "$mirror/ec-release-policy"
                expected_copy "$primary/task-policy@$task_policy" "$primary/task-policy" "$mirror/ec-task-policy"
                expected_copy "$primary/build-task-policy@$build_policy" "$primary/build-task-policy" "$mirror/ec-build_task-policy"
                expected_copy "$cli@$B" "$cli"
              fi
              if $task; then expected_copy "$bundle@$F" "$bundle"; fi
            } | sort > "$TMPDIR/expected"
            diff -u "$TMPDIR/expected" <(sort "$COPIES") || return
          done
        done
        : > "$COPIES"
        if FAIL_COPY=1 ./hack/tag-release-images.sh "$manifest" true true; then return 1; fi
        [[ $(wc -l < "$COPIES") -eq 1 ]]
      }
      expected_copy() {
        local src=$1 dest; shift
        for dest do echo "copy --all --preserve-digests docker://$src docker://$dest:konflux"; done
      }
      It "promotes exactly the selected rows, including B and F but never their inputs"
        When run check_promotions
        The status should be success
        The output should include "$bundle@$F"
      End

      It "preserves an existing catalog directory"
        mkdir "$catalog"
        touch "$catalog/keep"
        When run bind
        The status should be failure
        The stderr should include "$catalog"
        The path "$catalog/keep" should be file
        The path "$catalog/tasks" should not be exist
      End

      It "refuses to rebind features even with a new catalog directory"
        bind > /dev/null
        catalog="$TMPDIR/second-catalog"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "binding in $TMPDIR/features/validate_golden.feature"
      End

      It "rejects a bundle binding moved from the background into a scenario"
        file="$TMPDIR/features/validate_golden.feature"
        awk '/ using task bundle / {bundle=$0; next} {print} bundle && /^  Scenario:/ {print bundle; bundle=""}' "$file" > "$file.moved"
        mv "$file.moved" "$file"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "binding in $file"
      End

      It "rejects a policy binding before the first scenario"
        file="$TMPDIR/features/validate_golden.feature"
        sed -i '/^  Background:/a\      "policy": ["oci::quay.io/conforma/release-policy:latest"],' "$file"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "binding in $file"
      End

      It "refuses to run acceptance if a scenario lacks its policy binding"
        sed -i '0,/"policy":/s/"policy":/"not-policy":/' "$TMPDIR/features/validate_golden_ta.feature"
        When run bind
        The status should be failure
        The output should include "Extracted"
        The stderr should include "validate_golden_ta.feature"
      End
    End

    It "does not expose a release manifest if the retention push fails"
      export FAIL_PUSH=1
      When run script "$SCRIPT" --stage "$release"
      The status should be failure
      The stderr should include "resolving"
      The path "$release/images.json" should not be exist
    End

    Describe "digest read-back after the retention push"
      # The push succeeds, but the digest lookup fails or returns garbage.
      Parameters
        ''             'retention digest unavailable'
        'not-a-digest' 'Invalid digest for'
      End
      It "leaves no release manifest on read-back failure: $2"
        export RETENTION_DIGEST=$1
        When run script "$SCRIPT" --stage "$release"
        The status should be failure
        The stderr should include "$2"
        The path "$REG/tag" should be file
        The contents of file "$CRANE_LOG" should include "digest $bundle:rc-"
        The path "$release/images.json" should not be exist
      End
    End

    It "stops before the push when the Git StepAction cannot be pinned"
      yq -i '(.spec.steps[].ref.params[]? | select(.name == "revision").value) = "missing-branch"' "$REG/raw/verify-conforma-konflux-ta.yaml"
      When run script "$SCRIPT" --stage "$release"
      The status should be failure
      The stderr should include "Cannot resolve create-trusted-artifact revision missing-branch in"
      The stderr should include "verify-conforma-konflux-ta.yaml"
      The path "$REG/tag" should not be exist
      The path "$release/images.json" should not be exist
    End

    It "refuses to overwrite an existing release directory"
      mkdir "$release"
      When run script "$SCRIPT" --stage "$release"
      The status should be failure
      The stderr should include "$release"
      The path "$REG/tag" should not be exist
    End
  End

  It "keeps the generated release artifacts when policy comparison fails"
    export MOCK_CONTAINER_MODE="fail"
    When run script "$SCRIPT" --dry-run "${TMPDIR}/failed-release"
    The status should be failure
    The path "${TMPDIR}/failed-release/images.json" should be file
    The path "${TMPDIR}/failed-release/changelog.md" should be file
    The contents of file "${TMPDIR}/failed-release/changelog.md" should include "Policy Rule Changes"
    The stderr should include "Policy behavior comparison failed"
  End
End
