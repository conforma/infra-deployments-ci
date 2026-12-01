# Copyright The Conforma Contributors
# SPDX-License-Identifier: Apache-2.0

# Repository of the finished task bundle. Defined once so preparation,
# acceptance binding and promotion all select the same row.
def bundle_repo: "quay.io/conforma/tekton-task";

# The complete set of repositories CI may promote: the three policies with
# their enterprise-contract mirrors, plus the CLI and the finished bundle.
# quay.io/conforma/step-actions is deliberately absent: it is a build source
# recorded in builtFrom, never a promotion destination.
def repositories:
  def policy($name; $mirror): {image: ("quay.io/conforma/" + $name), mirrors: [("quay.io/enterprise-contract/" + $mirror)]};
  {policy: [policy("release-policy"; "ec-release-policy"),
            policy("task-policy"; "ec-task-policy"),
            policy("build-task-policy"; "ec-build_task-policy")],
   components: [{image: "quay.io/conforma/cli"}, {image: bundle_repo}]};

# Every row that may ship, from both sections of the manifest.
def rows: .policy[], .components[];

# The image@digest for one repository. Errors when the row is missing, so a
# caller can never fall back to a tag.
def pinned($repo): rows | select(.image == $repo) | "\(.image)@\(.digest)";

# Validate the entire manifest before any consumer sees a single row. Callers
# run this under --slurp, so a file holding two JSON documents, or trailing
# junk after the first, is rejected instead of silently truncated.
def prepared_manifest:
  # Destinations must equal the allowlist exactly. sort_by(.image) makes the
  # comparison order-free, so a missing row, a duplicate row or a foreign
  # mirror all fail here.
  def destinations: [.policy, .components] | map(map({image, mirrors}) | sort_by(.image));
  # Digests must be full, lowercase sha256 values.
  def digest: type == "string" and test("^sha256:[0-9a-f]{64}\\z");
  # builtFrom entries must name their repository by digest, never by tag.
  def source($repo): type == "string" and startswith($repo + "@") and (ltrimstr($repo + "@") | digest);
  # Each select() drops the document when its rule fails. If any of them
  # does, the output is empty and // turns that into a hard error, so the
  # caller exits instead of reading an unvalidated manifest.
  (select(length == 1) | .[0] |
   select((.policy | type == "array") and (.components | type == "array") and
          destinations == (repositories | destinations) and all(rows; .digest | digest)) |
   # The bundle row must be a prepared one: its digest is the finished
   # bundle, and builtFrom records where its definitions came from.
   select(.components[] | select(.image == bundle_repo) | .builtFrom |
          (.tasks | source(bundle_repo)) and (.stepActions | source("quay.io/conforma/step-actions"))))
  // error("Invalid or unprepared release manifest");
