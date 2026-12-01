# infra-deployments-ci

Keep infra-deployments updated with the latest Enterprise Contract components.

For the complete release process from changelog generation through image and
Tekton task publication, see [the release workflow guide](docs/RELEASE_WORKFLOW.md).

## Generate a policy behavior changelog

`hack/generate-changelog.sh` compares the current `:konflux` images with a
snapshot of the candidate digests. The `Policy Behavior Changes` section
validates the Golden container and Golden RPM targets four times in total.
Policy behavior differences are informational; failed image pulls, invalid
policy configuration, command failures, and malformed reports return an error.

The target images, display names, and policy collections are defined in
[`hack/policy-behavior/targets.json`](hack/policy-behavior/targets.json).
Each validation mounts
[`hack/policy-behavior/golden-policy.yaml`](hack/policy-behavior/golden-policy.yaml)
and injects the release-policy reference for that run and the collection for
that target.

### Prerequisites

The workflow requires:

- Bash, Docker or Podman, and `CONTAINER_ENGINE` when the engine is not Docker;
- `crane` for resolving immutable image digests;
- `jq` for JSON processing;
- Mike Farah's `yq` v4 for YAML processing;
- Git for source revision lookups;
- Go for the policy rule diff helper; and
- GitHub CLI (`gh`) for changelog pull-request titles.

Preparing a release also requires `tkn`, `openssl`, GNU `realpath`, `tar`,
`gzip` and local Quay credentials that can push to `quay.io/conforma/tekton-task`.
Only `--prepare` writes to Quay. It creates a unique `run-` tag, not `:konflux`.

The container engine must be running and able to pull from Quay. Anonymous
pulls are normally sufficient. If registry authentication is required, set
`REGISTRY_AUTH_FILE` to a Docker-compatible auth file; it is mounted read-only
inside the validation container. Set `REGISTRY_AUTH_DEST` if the container
engine expects the auth file at a different path.

Examples:

```bash
# Docker (the default)
docker info
unset CONTAINER_ENGINE

# Podman
podman info
export CONTAINER_ENGINE=podman

# Optional authenticated pulls
export REGISTRY_AUTH_FILE="$HOME/.docker/config.json"
```

### Release output and comparison inputs

The changelog takes its candidate images, commit revisions and rule diffs
from the same `images.json` as the behavior comparison. With `--prepare`,
the `tekton-task` row identifies the **finished bundle**. Its `builtFrom`
refs identify the task and StepAction sources, not images to promote.
If the behavior comparison fails, the files remain for diagnosis. Do not
submit them as a successful release.

The comparison uses:

- the current `quay.io/conforma/cli:konflux` and
  `oci::quay.io/conforma/release-policy:konflux` references;
- the exact candidate CLI and policy digests from the generated `images.json`;
- digest-pinned Golden container and Golden RPM images resolved during the
  comparison;
- the policy data configured by `hack/policy-behavior/golden-policy.yaml`; and
- a rendered policy file whose `spec.sources[0].policy` matches the release and
  whose `spec.sources[0].config.include` matches the target image.

Run the generator from the repository root:

```bash
./hack/generate-changelog.sh -                              # preview on stdout
./hack/generate-changelog.sh                                # preview in a timestamped directory
./hack/generate-changelog.sh --prepare releases/my-candidate # stage a release in a new directory
```

You can also pass an output directory without `--prepare` for a local preview.
Previews and historical manifests remain readable but are not eligible for
publication. For a direct behavior comparison, provide a candidate manifest:

```bash
./hack/policy-behavior/compare-policy-behavior.sh \
  --container-engine podman \
  releases/my-candidate/images.json
```

To compare two generated releases directly, provide both manifests:

```bash
./hack/policy-behavior/compare-policy-behavior.sh \
  --container-engine podman \
  releases/2026-08-11T17:36:11/images.json \
  releases/2026-09-10T17:30:44/images.json
```

The comparison report retains uncoded failures by their message and
deduplicates results repeated across multi-architecture components. A warning
that becomes a violation appears in both the removed-warnings and
added-violations rows.

### Verification

Run the shell syntax checks and the ShellSpec suite from the repository root:

```bash
bash -n hack/generate-changelog.sh
bash -n hack/policy-behavior/compare-policy-behavior.sh
shellspec
```
