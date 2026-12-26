This page documents the **release engineering topology** of `zuraffa_markdown`: a two-workflow GitHub Actions design in which a *continuous integration* pipeline guards every push and pull request, while a *separate* workflow turns the act of pushing a semantic-version tag into an irreversible publish to pub.dev. The central architectural insight is that **the tag is the release gate** — there is no manual publish step, no `develop` branch, and no human-in-the-loop approval between "CI is green" and "the package is public." Understanding this coupling is prerequisite to making any change to the package's version, its changelog, or its CI configuration.

Sources: [CONTRIBUTING.md](CONTRIBUTING.md#L96-L109)

## The Two-Workflow Topology

The repository defines exactly two workflows under `.github/workflows/`, and they are deliberately disjoint in both *trigger* and *privilege*. The CI workflow fires on branch activity and holds only read permissions; the publish workflow fires on tag activity and requests an OIDC identity token. This separation is the load-bearing decision of the entire release architecture: **code movement and artifact publication are decoupled event streams**, so unreleased work can accumulate safely on the trunk without any risk of accidental publication.

```mermaid
graph LR
    subgraph Events["Event Sources"]
        E1["push to main"]
        E2["pull_request"]
        E3["push tag vX.Y.Z"]
    end

    subgraph CI["flutter.yaml — Validate"]
        J1["validate<br/>macos-latest<br/>./validate.sh"]
        J2["integration-android<br/>ubuntu-latest<br/>Android emulator API 34"]
    end

    subgraph PUB["publish.yaml — Publish to pub.dev"]
        J3["publish<br/>ubuntu-latest<br/>id-token: write (OIDC)"]
    end

    E1 --> J1
    E1 --> J2
    E2 --> J1
    E2 --> J2
    E3 --> J3

    J1 -. "quality gate must<br/>already be green" .-> J3
    J3 --> R["flutter pub publish --force"]
    R --> PD["pub.dev registry"]
```

The dotted edge is the architectural contract that never appears as an explicit dependency in YAML: the publish job does **not** run `validate.sh`, does **not** run tests, and does **not** declare `needs:` against the CI jobs. It trusts entirely that a human pushed the tag *after* observing green CI on `main`.

Sources: [flutter.yaml](.github/workflows/flutter.yaml#L1-L17), [publish.yaml](.github/workflows/publish.yaml#L1-L26)

## Continuous Integration: Triggers and Job Matrix

The CI workflow runs on two event classes — pushes to `main` and all pull requests — and fans out into two parallel jobs on different operating systems. The `validate` job is the *static and unit* gate; the `integration-android` job is the *on-device behavioral* gate. Neither job declares the other as a dependency, so they execute concurrently and the workflow fails if either fails.

| Job | Runner | Trigger Surface | Toolchain Setup | Work Performed |
|---|---|---|---|---|
| `validate` | `macos-latest` | push to `main`, all PRs | `subosito/flutter-action@v2`, channel `stable` | `./validate.sh` (clean → pub get → format check → analyze → test) |
| `integration-android` | `ubuntu-latest` | push to `main`, all PRs | `actions/setup-java@v4` (temurin 17) + `flutter-action@v2` stable | KVM enablement → Android emulator boot → `flutter test integration_test` |

The choice of `macos-latest` for the validate job is not incidental — the package's golden render tests are **platform-specific** and render with real fonts, a constraint inherited from the upstream `flutter_markdown_plus` suite. Running validation on macOS keeps the golden baseline generation consistent with the platform the maintainers develop on.

Sources: [flutter.yaml](.github/workflows/flutter.yaml#L1-L17), [CHANGELOG.md](CHANGELOG.md#L18-L20)

## The Validation Gate: `validate.sh`

`validate.sh` is the single entry point for the static quality gate, and it is structured as a reusable `verifyFlutter` function invoked against the repository root. The script enables `set -e -x`, meaning **the first failing command aborts the entire job** and every executed command is echoed to the log for debuggability. The verification sequence is strictly ordered so that cheap, fast failures surface before expensive ones: formatting is checked before analysis, and analysis before the full test suite.

```mermaid
flowchart TD
    A["flutter --version"] --> B["flutter clean"]
    B --> C["flutter pub get"]
    C --> D["scripts/format.sh<br/>--set-exit-if-changed"]
    D --> E{"format clean?"}
    E -- "no" --> X["exit non-zero<br/>job fails"]
    E -- "yes" --> F["flutter analyze --no-pub ."]
    F --> G{"analyze clean?"}
    G -- "no" --> X
    G -- "yes" --> H["rm -rf coverage"]
    H --> I["flutter test"]
    I --> J{"tests pass?"}
    J -- "no" --> X
    J -- "yes" --> K["job succeeds"]
```

The `--set-exit-if-changed` flag is the critical detail: it converts formatting from a *mutating* operation into a *verification* operation. Without it, `dart format` would silently rewrite files and exit zero; with it, any file that would change causes a non-zero exit, failing the build. The same script therefore serves both local development (where it formats in place) and CI (where it only asserts).

Sources: [validate.sh](validate.sh#L1-L28), [CONTRIBUTING.md](CONTRIBUTING.md#L26-L32)

### The Formatting Sub-Script

`scripts/format.sh` centralizes formatting policy so that local pre-commit usage and CI verification cannot drift. It enforces a **120-character line width** — a value duplicated in both `pubspec.yaml`'s `formatter` block and `analysis_options.yaml` — and excludes generated artifacts from formatting via a regular expression covering `.g.dart`, `.mocks.dart`, `.gen.dart`, `.freezed.dart`, plugin registrants, and environment-specific Firebase option files.

| Mode | Flag | File Selection | Exit Behavior |
|---|---|---|---|
| Verify (CI) | `--set-exit-if-changed` | all tracked Dart files | non-zero if any file would change |
| Staged only | `--only-staged` | `git diff --cached` Dart files | formats in place, zero on no-op |
| Default (local) | *(none)* | all tracked Dart files | formats in place |

Both flags can be combined, and the script short-circuits with an explicit message when the candidate file set is empty — avoiding a spurious failure when a commit touches no Dart files.

Sources: [scripts/format.sh](scripts/format.sh#L1-L53), [pubspec.yaml](pubspec.yaml#L46-L47), [analysis_options.yaml](analysis_options.yaml#L29-L30)

## On-Device Integration Tests in CI

The second CI job exercises the example application on a real Android emulator rather than a host test runner. This job carries three additional setup concerns absent from the validate job: a Java runtime for the Gradle build, hardware-accelerated virtualization, and emulator boot.

The **KVM enablement** step is required because GitHub-hosted Ubuntu runners need explicit udev rules to expose `/dev/kvm` to the runner user; without it the emulator falls back to software emulation and either times out or fails to boot. The emulator is then launched through `reactivecircus/android-emulator-runner@v2` with a concrete hardware profile — API level 34, `x86_64` architecture, `pixel_6` device — and the test script is inlined as `cd example && flutter pub get && flutter test integration_test`.

This inline script is the CI mirror of the repository's `scripts/integration_test.sh`, which exists so maintainers can reproduce the identical test invocation locally. The local script parameterizes the device via an `ANDROID_DEVICE` environment variable and **omits the `-d` flag entirely when unset**, allowing the single booted emulator to be auto-selected — precisely the CI condition.

| Concern | CI Implementation | Local Equivalent |
|---|---|---|
| Device selection | auto-selected (single emulator) | `ANDROID_DEVICE=emulator-5554` or auto |
| Working directory | `cd example` | `cd "$(dirname "$0")/../example"` |
| Dependency resolution | `flutter pub get` | `flutter pub get` |
| Test target | `integration_test` | `integration_test` |

Sources: [flutter.yaml](.github/workflows/flutter.yaml#L19-L43), [scripts/integration_test.sh](scripts/integration_test.sh#L1-L20)

## Tag-Triggered Publishing

The publish workflow is intentionally minimal — 26 lines that do nothing but resolve dependencies and publish. Its trigger is a **tag pattern**, not a branch: `v[0-9]+.[0-9]+.[0-9]+`. This regex is the contract between the repository's version string and the public registry, and it is enforced by convention rather than by tooling: `pubspec.yaml` declares `version: 7.6.2`, `CHANGELOG.md` opens with `## 7.6.2`, and the pushed tag must be `v7.6.2` for the three to agree.

```mermaid
sequenceDiagram
    participant Dev as Maintainer
    participant GH as GitHub (main)
    participant Tag as Git Tag vX.Y.Z
    participant WF as publish.yaml
    participant OIDC as OIDC Provider
    participant Pub as pub.dev

    Dev->>GH: merge release PR (CI green)
    Dev->>GH: bump pubspec version + CHANGELOG
    Dev->>Tag: git push origin vX.Y.Z
    Tag->>WF: triggers on tag pattern match
    WF->>OIDC: request id-token (id-token: write)
    OIDC-->>WF: short-lived identity token
    WF->>WF: flutter pub get
    WF->>Pub: flutter pub publish --force
    Note over Pub: version indexed in ~10 min<br/>publish is irreversible
```

The `--force` flag suppresses the interactive confirmation prompt that `flutter pub publish` normally presents, which is mandatory in a non-interactive runner. The workflow also contains a commented-out placeholder (`# - run: dart tool/generate-code.dart`) marking the intended insertion point for any code-generation step a future release might require.

Sources: [publish.yaml](.github/workflows/publish.yaml#L1-L26), [pubspec.yaml](pubspec.yaml#L9), [CHANGELOG.md](CHANGELOG.md#L1-L2)

### OIDC and the Trust Model

The publish job declares `permissions: id-token: write`, which is the entire authentication mechanism. There is **no long-lived secret** in the repository — no `PUBDEV_TOKEN`, no `secrets.*` reference anywhere in the workflow. Instead, GitHub's OIDC provider mints a short-lived identity token that pub.dev's package administration has been configured to trust. This is a materially stronger posture than a stored token: the credential cannot leak from the repository because it does not exist in the repository, and it is valid only for the duration of the job.

A notable precision point is that the publish workflow pins **older action versions** than the CI workflow — `actions/checkout@v3` and `dart-lang/setup-dart@v1`, versus `checkout@v4` and `setup-java@v4` in CI. This is a verifiable asymmetry in the current configuration rather than a functional defect, but it is the kind of drift that a maintenance pass should reconcile.

Sources: [publish.yaml](.github/workflows/publish.yaml#L11-L20), [flutter.yaml](.github/workflows/flutter.yaml#L11-L28)

## The Release Flow

The release procedure is trunk-based with an explicit tag gate. `main` serves simultaneously as the trunk *and* the release branch; the tag requirement is what makes this safe, because merging to `main` alone never publishes anything. The documented sequence is a five-step path from feature branch to public registry.

| Step | Action | Gate |
|---|---|---|
| 1 | Create a `release/vX.Y.Z` (or `fix/...`) branch | — |
| 2 | Open a PR into `main` | — |
| 3 | Wait for CI green, then merge (merge commit) | `flutter.yaml` both jobs pass |
| 4 | Bump `pubspec.yaml` version, update `CHANGELOG.md` | version/tag/changelog agreement |
| 5 | Push the `vX.Y.Z` tag | **publishes — irreversible** |

Steps 4 and 5 are the only irreversible pair, and they are separated by a deliberate human decision point. The git history confirms the pattern held in practice: tag `v1.0.12` points at the merge commit `75d08fd` on `origin/main`, and tag `v1.0.11` points at `fed25ea`, each immediately following a release-scoped merge.

Sources: [CONTRIBUTING.md](CONTRIBUTING.md#L111-L117), [CONTRIBUTING.md](CONTRIBUTING.md#L108-L109)

## Operational Gotchas

Four behaviors of this topology are non-obvious and have caused confusion historically. Each is documented in the contributing guide and each is verifiable against the workflow definitions.

| Gotcha | Explanation | Practical Response |
|---|---|---|
| Tag creation is restricted | A branch-protection ruleset limits tag *creation*; the maintainer holds bypass | `git push origin vX.Y.Z` succeeds with a "Bypassed rule violations" notice — expected, not an error |
| pub.dev indexing lag | The registry takes up to ~10 minutes to index a new version | The API and listing lag a successful publish; do not re-publish |
| Publishing is irreversible | A published version cannot be unpublished | Treat step 5 as a one-way door |
| Community PRs may not auto-close | PRs re-implemented locally rather than merged will not auto-close on push | Close manually with credit, or use `Fixes #NNN` in the PR body |

A fifth observation concerns local toolchain pinning. The repository carries an `.fvmrc` pinning Flutter `3.29.0`, while `pubspec.yaml` declares a floor of `flutter: ">=3.47.0"` and both CI jobs install the `stable` channel. The FVM pin is therefore **stale relative to the declared SDK floor** — CI is the authoritative toolchain, and the local pin will not satisfy the package's own environment constraint.

Sources: [CONTRIBUTING.md](CONTRIBUTING.md#L119-L128), [.fvmrc](.fvmrc#L1-L3), [pubspec.yaml](pubspec.yaml#L11-L13)

## Package Contents and Publish Hygiene

Because `flutter pub publish` uploads the working tree, the `.pubignore` file is part of the release surface. It excludes the example application's build artifacts, Gradle and iOS caches, generated plugin registrants, and — notably — a locally symlinked sibling package (`flutter_markdown_plus_latex/`) used only for cross-package development. The same exclusions are mirrored in `analysis_options.yaml`'s `exclude` block, keeping the analyzer from descending into the symlink or `build/`.

The `pubspec.yaml` metadata that shapes the pub.dev listing is equally part of the release: three `screenshots` entries pointing at `screenshots/formatting.png`, `screenshots/tables.png`, and `screenshots/code.png`, plus four `topics` (`markdown`, `material-ui`, `widgets`, `zuraffa`) that drive registry discovery.

Sources: [.pubignore](.pubignore#L1-L33), [analysis_options.yaml](analysis_options.yaml#L20-L27), [pubspec.yaml](pubspec.yaml#L32-L44)

## Reproducing the Pipeline Locally

Every CI stage has a local counterpart, which means a maintainer can achieve a fully green pipeline before pushing the tag. This is the practical mechanism by which the "CI must already be green" contract is upheld.

| CI Stage | Local Command |
|---|---|
| `validate` job | `./validate.sh` |
| Format verification only | `sh ./scripts/format.sh --set-exit-if-changed` |
| Static analysis only | `flutter analyze --no-pub .` |
| Unit + golden tests | `flutter test` (or `flutter test test/all.dart`) |
| Android integration job | `sh ./scripts/integration_test.sh` (or with `ANDROID_DEVICE=emulator-5554`) |
| Publish dry-run inspection | `flutter pub publish --dry-run` |

The final row is the recommended pre-tag sanity check: `--dry-run` performs the same packaging and validation that the real publish would, including `.pubignore` handling, without uploading anything.

Sources: [CONTRIBUTING.md](CONTRIBUTING.md#L14-L44), [validate.sh](validate.sh#L24-L28), [scripts/integration_test.sh](scripts/integration_test.sh#L4-L19)

## Where to Go Next

The CI and publishing layer sits downstream of everything else in the package. To understand what the validation gate is actually protecting, read [Unit, Golden, and On-Device Integration Test Suites](13-unit-golden-and-on-device-integration-test-suites) for the composition of `test/all.dart` and the golden baseline strategy. For the inherited defect backlog that a release must be triaged against before a version bump, continue to [Inherited Issue Backlog and Triage Status](15-inherited-issue-backlog-and-triage-status). To see the styling surface that the `material_ui` migration in 7.6.1 reshaped — and which the SDK-floor bump to Flutter 3.47.0 was driven by — refer back to [Theme Family Detection across material_ui and SDK Themes](9-theme-family-detection-across-material_ui-and-sdk-themes).