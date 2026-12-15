# Publishing zuraffa_markdown

This package is published to pub.dev under the **zuraffa.com** publisher.

## Tag-triggered, no local publish

Publishing is driven by `.github/workflows/publish.yaml`: a pushed tag matching
the pub.dev tag pattern (`v{{version}}`, e.g. `v8.0.0` or `v8.0.0-dev.1`)
starts a job that runs `flutter pub publish --force` authenticated through
pub.dev **OIDC** (configured in the pub.dev package admin - no token lives in
the repo). **Pushing the tag IS the publish action**; there is no manual
`pub publish` step, and it is irreversible - a published version cannot be
unpublished.

## Steps

1. Bump `version:` in `pubspec.yaml` (see the mono-version policy below).
2. Add the release entry to `CHANGELOG.md`.
3. `flutter pub get`
4. `sh ./scripts/format.sh --set-exit-if-changed && flutter analyze --no-pub . && flutter test --concurrency=2`
5. `dart run scripts/api_snapshot.dart --check` - the public API golden must be
   current (`dart run scripts/api_snapshot.dart > api.txt` refreshes it).
6. `flutter pub publish --dry-run` - must report no errors.
7. Commit, push the branch, and merge through the pool (never merge by hand).
8. Push the tag: `git push origin vX.Y.Z`.

## No local development override

There is no `dependency_overrides:` block pointing at a local checkout of a
sibling package. The published constraints in `pubspec.yaml` resolve the v8
family from pub.dev; nothing needs to be removed before publishing and nothing
restored afterwards.

## Mono version policy

Every package in the Zuraffa fleet shares one version line: during the v8
prerelease cycle the family moves together on `8.0.0-dev.N` (each package has
its own dev counter), and a fleet release makes them all one number. The fleet
bump is done from the core repository's `scripts/update_fleet.sh <version>`,
never by hand-editing a dozen `pubspec.yaml` files. Whenever the version is
updated:

- the install/migration snippets in this repo's `README.md` MUST be updated to
  that version in the same change - no old version constraint may linger;
- `CHANGELOG.md` gets the release entry;
- dependency constraints on the Zuraffa family packages move to the matching
  line (`zuraffa_ui: ^8.0.0-dev.40` today) in the same bump.

## The lockfile is what ships

`pubspec.lock` is committed on purpose: it is the resolution CI and consumers
actually get. Before a release, compare what the manifest declares with what
the lock resolves (`flutter pub get`, then `dart pub outdated`); an upgrade the
constraint holds back is filed as a GitHub chore issue, never silently left on
the table. Never delete the committed lockfile to force a resolve.
