# Fork instructions

This is a personal fork of AeroSpace. `FORK.md` describes the branches, the build and the patch list. Upstream's own development notes are in `dev-docs/development.md`.

## Keeping the fork rebaseable

- Work on the `alberto` branch. `main` only ever mirrors `upstream/main`.
- Keep each change small and self-contained, one feature or ported fix per commit or short series. No unrelated refactoring, reformatting or renames of upstream code, because every touched line can conflict on the next rebase.
- Put fork features behind a config key that defaults to on, so that the fork's behavior is the default and setting every key to `false` gives upstream's behavior. Unit tests start from the defaults: when a key changes what an upstream test checks, turn the key off in `setUpWorkspacesForTests` and turn it on in the fork's own tests. Minimal cosmetic UI changes, such as menu bar tweaks that don't affect window management, may skip the key. Parse new keys in `Sources/AppBundle/config/parseConfig.swift` next to upstream's, and add them to `docs/config-examples/default-config.toml` only if upstream's tests require it.
- Prefer new files for new logic and keep the edits to upstream files to the call sites.
- A commit that ports an upstream pull request ends with a `Ports nikitabobko/AeroSpace#<number>` line, and keeps the original author with `--author` when the code is substantially theirs.
- Add every commit to the Patches table in `FORK.md` in the same commit: subject, source, config key, and when to drop it.
- Before porting an open upstream pull request, check whether upstream `main` already contains the fix.

## Environment

- The build scripts need swiftly and Homebrew's bash on `PATH`: run `source ~/.swiftly/env.sh` and put `/opt/homebrew/bin` first.
- Downloads by swiftly and by `script/install-dep.sh` (xcodegen, swiftlint, swiftformat, periphery) may fail inside a network sandbox.
- Swift files, new ones included, use upstream's SwiftFormat style with 4-space indentation; `lint.sh` rewrites them. Other new fork files, such as the scripts in `fork/`, use tabs.

## Testing

- `./test.sh` runs the debug build, unit tests, `lint.sh`, `generate.sh` and an uncommitted-files check. Run it on a committed tree; the last check fails while changes are uncommitted.
- During development, `./swift-test.sh` runs only the unit tests. To run one suite, call `swift test --filter <SuiteName>` after sourcing `script/setup.sh`.
- Unit tests use `TestWindow` and `TestApp` from `Sources/AppBundleTests`, not real windows, so tree and focus logic can be covered without the Accessibility API. Behavior that depends on real windows must also be checked by building with `fork/build.sh --install` and using it.
- `fork/sync.sh` rebases onto upstream and runs `./test.sh`.
