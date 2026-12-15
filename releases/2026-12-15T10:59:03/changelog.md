# Konflux Policy Release

> Conforma policy update for Red Hat's Konflux deployment.

## Images

- **release-policy** — `sha256:36366e418d4fa734c2ef33ae8e79d0d7e179b3e57cc5b96683de83d814ca4e17`
- **task-policy** — `sha256:16a3ba03b2cd30bccc09d1329bdbc5c81d2828afc85190a2e547bb6537246f52`
- **build-task-policy** — `sha256:f2201429bf96358956606b8833b28e2c931c354e8d64f80b1e246538f89ce554`
- **cli** — `sha256:0d51b2d890b6c5cfd85447716868705b4ba3d5c5c3306e8a3efb516e0f0febd1`
- **tekton-task** — `sha256:8fface6e004e2193b4ff2c566e266088e26945b78014c0e82f354acd8b6b8c8e`

## Changes Since Last Release

### [conforma/policy](https://github.com/conforma/policy)

Source commits: [`e1d2b116..dec60dc5`](https://github.com/conforma/policy/compare/e1d2b116...dec60dc5)

- [#2006](https://github.com/conforma/policy/pull/2006) — Release time CVE improvements
- [#2005](https://github.com/conforma/policy/pull/2005) — Add @redhat_security to four prodsec-mapped rules
- [#2000](https://github.com/conforma/policy/pull/2000) — chore: update fullsend per-repo installation
- [#1977](https://github.com/conforma/policy/pull/1977) — fix(policy): reject malformed rule data instead of skipping checks
- [#1985](https://github.com/conforma/policy/pull/1985) — Update security updates (gomod) [SECURITY] (minor)
- [#1995](https://github.com/conforma/policy/pull/1995) — Fix typo in 'verifing' to 'verifying'
- [#1992](https://github.com/conforma/policy/pull/1992) — 🚨 Update dependency ubuntu to v26
- [#1988](https://github.com/conforma/policy/pull/1988) — docs(agents): add undefined-propagation completeness check to review checklist
- [#1993](https://github.com/conforma/policy/pull/1993) — chore(deps): Update klauspost/compress (main)
- [#1989](https://github.com/conforma/policy/pull/1989) — chore(KFLUXDP-1452): converge to the v0.58.0 managed install
- [#1990](https://github.com/conforma/policy/pull/1990) — Remove obsolete PR size labeling workflow
- [#1954](https://github.com/conforma/policy/pull/1954) — fix: close image and attestation validation gaps (EC-2238)
- [#1980](https://github.com/conforma/policy/pull/1980) — chore(deps): Update golang, x/net, buildkit & containerd/v2 (main)
- [#1978](https://github.com/conforma/policy/pull/1978) — chore(fullsend): update to v0.55.0
- [#1961](https://github.com/conforma/policy/pull/1961) — fix(olm): gate operand NetworkPolicy RBAC on workload creation
- [#1971](https://github.com/conforma/policy/pull/1971) — fix(EC-2271): read file path from stdin JSON in Claude Code rego fmt hook
- [#1976](https://github.com/conforma/policy/pull/1976) — Use lowercase rhsa for collector CVE data

### [conforma/cli](https://github.com/conforma/cli)

Source commits: [`0ff104c4..712fb8c9`](https://github.com/conforma/cli/compare/0ff104c4...712fb8c9)

- [#3597](https://github.com/conforma/cli/pull/3597) — Bump conforma/go-containerregistry
- [#3132](https://github.com/conforma/cli/pull/3132) — 🚨 Update github actions (main) (major)
- [#3755](https://github.com/conforma/cli/pull/3755) — Update github actions (main)
- [#3368](https://github.com/conforma/cli/pull/3368) — Update registry.access.redhat.com/ubi9/go-toolset Docker tag to v1.26.10-1794208260 (main)
- [#3691](https://github.com/conforma/cli/pull/3691) — Update module github.com/sigstore/cosign/v2 to v2.6.3 [SECURITY] (main)
- [#3772](https://github.com/conforma/cli/pull/3772) — Discover active release branches in maintenance scripts (EC-2384)
- [#3779](https://github.com/conforma/cli/pull/3779) — Update github actions (main)
- [#3660](https://github.com/conforma/cli/pull/3660) — Update github actions (main) (patch)
- [#3767](https://github.com/conforma/cli/pull/3767) — Add fixed-rhsa-check task to build pipelines
- [#3768](https://github.com/conforma/cli/pull/3768) — chore(KFLUXDP-1449): converge to the v0.58.0 managed install
- [#3773](https://github.com/conforma/cli/pull/3773) — Remove obsolete PR size labeling workflow
- [#3774](https://github.com/conforma/cli/pull/3774) — chore(deps): Update ubi-minimal base image (main)
- [#3732](https://github.com/conforma/cli/pull/3732) — Update module go.opentelemetry.io/otel/trace to v1.47.0 [SECURITY] (main)
- [#3754](https://github.com/conforma/cli/pull/3754) — Update module go.opentelemetry.io/otel to v1.47.0 [SECURITY] (main)
- [#3766](https://github.com/conforma/cli/pull/3766) — skip fullsend reviews for `renovate[bot]` PRs
- [#3765](https://github.com/conforma/cli/pull/3765) — Update Konflux references (main) (minor)
- [#3630](https://github.com/conforma/cli/pull/3630) — Add browser-safe playground evaluator
- [#3761](https://github.com/conforma/cli/pull/3761) — Opt CLI into Renovate release-branch updates
- [#3731](https://github.com/conforma/cli/pull/3731) — Update module go.opentelemetry.io/otel/sdk to v1.47.0 [SECURITY] (main)
- [#3762](https://github.com/conforma/cli/pull/3762) — chore(deps): Update x/net, buildkit & containerd/v2 (main)
- [#3760](https://github.com/conforma/cli/pull/3760) — docs(EC-2357): document addlicense enforcement scope in AGENTS.md
- [#3741](https://github.com/conforma/cli/pull/3741) — fix(EC-2271): read file path from stdin JSON in Claude Code gofmt hook
- [#3759](https://github.com/conforma/cli/pull/3759) — Avoid opening the same Go module upgrade PR twice
- [#3721](https://github.com/conforma/cli/pull/3721) — docs(#3720): add COLLECTOR_DATA threat to THREAT_MODEL.md
- [#3686](https://github.com/conforma/cli/pull/3686) — chore(fullsend): update to v0.55.0
- [#3745](https://github.com/conforma/cli/pull/3745) — Add rpms.lock.yaml to the protected paths used by the review agent
- [#3663](https://github.com/conforma/cli/pull/3663) — Build yq for Conforma CLI images, avoid needless kubectl cross-compiles

## Policy Rule Changes

### release-policy

#### Added (22 rules)

**deny**

- **[Known attestation type found (v2)](https://conforma.dev/docs/policy/packages/release_attestation_type.html#attestation_type__known_attestation_type_v2)** — Confirm each selected PipelineRun statement has a known attestation type, including a named rejection when the _type field is missing.<br>Effective: 2027-02-15 · Collections: minimal, redhat, redhat_rpms, slsa3, redhat_security
- **[Known attestation types provided (v2)](https://conforma.dev/docs/policy/packages/release_attestation_type.html#attestation_type__known_attestation_types_provided_v2)** — Confirm the `known_attestation_types` rule data was provided in the expected format. Unlike known_attestation_types_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: minimal, redhat, redhat_rpms, policy_data, redhat_security
- **[Allowed base image registry prefixes list or signing identity was provided (v2)](https://conforma.dev/docs/policy/packages/release_base_image_registries.html#base_image_registries__allowed_registries_provided_v2)** — Confirm that either the `allowed_registry_prefixes` or a `signing_identities` entry was provided, since at least one is required by the policy rules in this package. Unlike allowed_registries_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: minimal, redhat, policy_data, redhat_security
- **[disallowed_platform_patterns format (v2)](https://conforma.dev/docs/policy/packages/release_buildah_build_task.html#buildah_build_task__disallowed_platform_patterns_pattern_v2)** — Confirm the `disallowed_platform_patterns` rule data, if provided matches the expected format. Unlike disallowed_platform_patterns_pattern, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, policy_data
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_cve.html#cve__rule_data_provided_v2)** — Confirm the expected rule data keys have been provided in the expected format. The keys are `restrict_cve_security_levels`,	`warn_cve_security_levels`, `restrict_unpatched_cve_security_levels`, and `warn_unpatched_cve_security_levels`. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: minimal, redhat, policy_data, redhat_security
- **[PipelineRun params provided (v2)](https://conforma.dev/docs/policy/packages/release_external_parameters.html#external_parameters__pipeline_run_params_provided_v2)** — Confirm the `pipeline_run_params` rule data was provided in the expected format. Unlike pipeline_run_params_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: policy_data, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_github_certificate.html#github_certificate__rule_data_provided_v2)** — Confirm the expected rule data keys have been provided in the expected format. The keys are `allowed_gh_workflow_repos`, `allowed_gh_workflow_refs`, `allowed_gh_workflow_names`, and `allowed_gh_workflow_triggers`. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: github, policy_data, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_labels.html#labels__rule_data_provided_v2)** — Confirm the expected rule data keys have been provided in the expected format. The keys are `required_labels`,	`fbc_required_labels`, `optional_labels`, `fbc_optional_labels`, `disallowed_inherited_labels`, `fbc_disallowed_inherited_labels`, and `deprecated_labels`. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, policy_data, redhat_security
- **[Required OLM feature annotations list provided (v2)](https://conforma.dev/docs/policy/packages/release_olm.html#olm__required_olm_features_annotations_provided_v2)** — Confirm the `required_olm_features_annotations` and `allowed_olm_image_registry_prefixes` rule data was provided, since it's required by the policy rules in this package. Unlike required_olm_features_annotations_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, policy_data
- **[Runtime CVE data is present and valid](https://conforma.dev/docs/policy/packages/release_release_time_cve.html#release_time_cve__cve_collector_data_valid)** — Require runtime collector data with `rhsa` CRITICAL and IMPORTANT arrays and validate advisory IDs, release timestamps, CVE entries, and affected component names. Require input.component_name to associate advisories with the evaluated component. Empty severity arrays represent a successful collection with no advisories. <br>Effective: 2027-07-01 · Collections: 
- **[No blocking fixed CVEs](https://conforma.dev/docs/policy/packages/release_release_time_cve.html#release_time_cve__no_blocking_cves)** — When a fixed CVE with "Critical" or "Important" severity is detected, a warning is produced. If the CVE fix has been available longer than the configured grace period for that severity, a violation is produced. The default grace period is 30 days for "Critical" severity CVEs and 90 days for "Important" CVEs. <br>Effective: 2027-07-01 · Collections: 
- **[Grace-period rule data is valid](https://conforma.dev/docs/policy/packages/release_release_time_cve.html#release_time_cve__rule_data_valid)** — Confirm that release_time_cve_leeway specifies non-negative integer day counts for the supported advisory severity levels. Omitted severities use the defaults. <br>Effective: 2027-07-01 · Collections: 
- **[Rule data (v2)](https://conforma.dev/docs/policy/packages/release_rpm_ostree_task.html#rpm_ostree_task__rule_data_v2)** — Verify the rule data used by this package, `allowed_rpm_ostree_builder_image_prefixes`, is in the expected format. Unlike rule_data, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, redhat_security
- **[Known repo id list provided (v2)](https://conforma.dev/docs/policy/packages/release_rpm_repos.html#rpm_repos__rule_data_provided_v2)** — A list of known and permitted repository ids should be available in the rule data. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, redhat_rpms, policy_data, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_rpm_signature.html#rpm_signature__rule_data_provided_v2)** — Confirm the expected `allowed_rpm_signature_keys` rule data key has been provided in the expected format. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, redhat_rpms, policy_data, redhat_security
- **[Disallowed packages list is provided (v2)](https://conforma.dev/docs/policy/packages/release_sbom.html#sbom__disallowed_packages_provided_v2)** — Confirm the `disallowed_packages` and `disallowed_attributes` rule data were provided, since they are required by the policy rules in this package. Unlike disallowed_packages_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, policy_data, redhat_rpms, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_schedule.html#schedule__rule_data_provided_v2)** — Confirm schedule rule data keys use the expected formats. `disallowed_dates` must be a unique array of strings; see Date Restriction for supported date and range formats. `disallowed_weekdays` remains a unique array of weekday names. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, policy_data
- **[Allowed builder IDs provided (v2)](https://conforma.dev/docs/policy/packages/release_slsa_build_build_service.html#slsa_build_build_service__allowed_builder_ids_provided_v2)** — Confirm the `allowed_builder_ids` rule data was provided, since it is required by the policy rules in this package. Unlike allowed_builder_ids_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: slsa3, redhat, redhat_rpms, policy_data, redhat_security
- **[Allowed predicate types provided (v2)](https://conforma.dev/docs/policy/packages/release_slsa_provenance_available.html#slsa_provenance_available__allowed_predicate_types_provided_v2)** — Confirm the `allowed_predicate_types` rule data was provided, since it is required by the policy rules in this package. Unlike allowed_predicate_types_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: minimal, slsa3, redhat, redhat_rpms, policy_data, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_slsa_source_correlated.html#slsa_source_correlated__rule_data_provided_v2)** — Confirm the expected rule data keys have been provided in the expected format. The keys are `supported_vcs` and `supported_digests`. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: minimal, slsa3, redhat, redhat_rpms, policy_data, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_test.html#test__rule_data_provided_v2)** — Confirm the expected rule data keys have been provided in the expected format. The keys are `supported_tests_results`, `failed_tests_results`, `informative_tests`, `erred_tests_results`, `skipped_tests_results`, and `warned_tests_results`. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, policy_data, redhat_security
- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/release_test_attestation.html#test_attestation__rule_data_provided_v2)** — Confirm the expected rule data keys have been provided in the expected format. The keys are "supported_test_attestation_results", "failed_test_attestation_results", "erred_test_attestation_results", "skipped_test_attestation_results", "warned_test_attestation_results", and "informative_test_attestations". Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat, redhat_security, policy_data

#### Removed (3 rules)

**deny**

- **[CVEs past their release-time grace period](https://conforma.dev/docs/policy/packages/release_release_time_cve.html#release_time_cve__advisory_grace_period_expired)** — Block releases containing CVEs in RHSA advisories after the severity-specific grace period. Without configuration the defaults are 30 days for CRITICAL and 60 for IMPORTANT. If `release_time_cve_leeway` is configured, omitted severities have no grace period (0 days). Advisory data is expected in the `collector_data` runtime data key under `rhsa`. Only advisories listing input.component_name in their components apply.<br>Collections: redhat, redhat_security
- **[Release-time CVE leeway rule data provided](https://conforma.dev/docs/policy/packages/release_release_time_cve.html#release_time_cve__rule_data_provided)** — Confirm that release_time_cve_leeway specifies non-negative integer day counts for the supported advisory severity levels.<br>Collections: redhat, redhat_security, policy_data
- **[Release-time CVE data format](https://conforma.dev/docs/policy/packages/release_release_time_cve.html#release_time_cve__runtime_data_format)** — Require runtime collector data with `rhsa` CRITICAL and IMPORTANT arrays and validate advisory IDs, release timestamps, CVE entries, and affected component names. Require input.component_name to associate advisories with the evaluated component. Empty severity arrays represent a successful collection with no advisories.<br>Collections: redhat, redhat_security

<details>
<summary>Task and build policy changes</summary>


### task-policy

#### Added (4 rules)

**deny**

- **[Rule data provided (v2)](https://conforma.dev/docs/policy/packages/task_results.html#results__rule_data_provided_v2)** — Confirm the expected `required_task_results` rule data key has been provided in the expected format. Unlike rule_data_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: 
- **[Permitted step image registry prefix list provided (v2)](https://conforma.dev/docs/policy/packages/task_step_image_registries.html#step_image_registries__step_image_registry_prefix_list_provided_v2)** — Confirm the `allowed_step_image_registry_prefixes` rule data was provided, since it's required by the policy rules in this package. Unlike step_image_registry_prefix_list_provided, a present value of the wrong type (for example a scalar or a string containing JSON text) is rejected instead of silently skipping the check.<br>Effective: 2027-02-15 · Collections: redhat_security
- **[Step images come from permitted registry (v2)](https://conforma.dev/docs/policy/packages/task_step_image_registries.html#step_image_registries__step_images_permitted_v2)** — Confirm every existing Task step has a nonempty string image reference from an allowed registry. Missing and wrong-typed image values are rejected.<br>Effective: 2027-02-15 · Collections: redhat_security
- **[Step images are valid (v2)](https://conforma.dev/docs/policy/packages/task_step_images.html#step_images__step_images_accessible_v2)** — Confirm every existing Task step has a nonempty string image reference that is accessible. Missing and wrong-typed image values are rejected.<br>Effective: 2027-02-15 · Collections: 

### build-task-policy

No rule changes.

</details>

## Policy Behavior Changes

- Current CLI: `quay.io/conforma/cli:konflux`
- Candidate CLI: `quay.io/conforma/cli@sha256:0d51b2d890b6c5cfd85447716868705b4ba3d5c5c3306e8a3efb516e0f0febd1`
- Current policy: `oci::quay.io/conforma/release-policy:konflux`
- Candidate policy: `oci::quay.io/conforma/release-policy@sha256:36366e418d4fa734c2ef33ae8e79d0d7e179b3e57cc5b96683de83d814ca4e17`
- Effective time: `2026-12-15T11:00:08Z`
- Policy template: `hack/policy-behavior/golden-policy.yaml`
- Policy data: `["oci::quay.io/redhat-konflux/policy-data:latest"]`

### Golden container

- Target image: `quay.io/konflux-ci/ec-golden-image@sha256:9d5b1359a3aa13f407c75c9e7aeec571267284bc145b201a89fae9f5420ab1b1`
- Policy collection: `@redhat`

No behavior changes.

### Golden RPM

- Target image: `image-rbac-proxy.apps.stone-prod-p02.hjvn.p1.openshiftapps.com/redhat-user-workloads/rhtap-contract-tenant/golden-rpm/golden-rpm@sha256:cd54bf6d8ab45b5a7a2323cdb16e188cbf1f209b027a225a31e2004af3143772`
- Policy collection: `@redhat_rpms`

No behavior changes.

