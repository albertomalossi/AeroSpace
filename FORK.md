# AeroSpace, personal fork

A personal build of [AeroSpace](https://github.com/nikitabobko/AeroSpace) kept on top of upstream `main`. Upstream's [guide](https://nikitabobko.github.io/AeroSpace/guide) applies to everything not listed here.

## Branches

- `main` mirrors `nikitabobko/AeroSpace` `main` and carries no changes of its own.
- `alberto` is `main` plus the commits listed under [Patches](#patches). It is rebased onto upstream rather than merged, so the fork's changes always sit on top.

## Requirements

- Xcode, with the version upstream's `versions.sh` expects
- [swiftly](https://github.com/swiftlang/swiftly) and Homebrew's `bash` (version 5 or later): `brew install swiftly bash`, then `swiftly init` and `swiftly install` in this folder
- A codesigning identity. `fork/build.sh` uses the first "Apple Development" identity in your keychain, or the identity named in `AEROSPACE_CODESIGN_IDENTITY`

## Build and install

```sh
fork/build.sh            # signed app and CLI in .release
fork/build.sh --install  # also replaces /Applications/AeroSpace.app and /opt/homebrew/bin/aerospace
```

`--install` quits AeroSpace, copies the new build into place and starts it again. Uninstall the Homebrew cask first (`brew uninstall --cask aerospace`); the config in `~/.config/aerospace` is not touched. The app keeps upstream's bundle identifier, so existing configs and scripts that call `/opt/homebrew/bin/aerospace` keep working.

macOS ties the Accessibility permission to the app's signature. The first time the signed build replaces another build, remove the old AeroSpace entry in System Settings › Privacy & Security › Accessibility and allow the new one. Later builds signed with the same identity keep the permission.

## Settings

The fork adds these keys to `aerospace.toml`. `hide-extra-monitors-in-menu-bar` defaults to `true` and the others to `false`. With every key set to `false`, the fork behaves like upstream. Upstream AeroSpace rejects them, so remove them before going back to a stock build.

| Key | Effect when `true` |
|---|---|
| `cover-hide-corner` | Windows of hidden workspaces are parked at the very edge of the screen, and a strip 2 points wide and 128 tall covers the part macOS keeps on screen, so nothing shows in the corner. Covered windows also count as occluded, so apps stop rendering them. When neither bottom corner reaches another screen, the corner away from a visible Dock is used, because macOS keeps more of a window on screen next to the Dock than the strip covers. |
| `enable-longer-side-split` | A tiling window that enters a workspace takes half of the most recent tile, split along the tile's longer side, instead of becoming one more column or row. This covers new windows, windows sent with `move-node-to-workspace` or `move-node-to-monitor` (on a hidden workspace too), `layout tiling`, unminimized windows, windows of unhidden apps and windows leaving macOS fullscreen. When either window of a split closes, the other one gets the whole tile back. The focused tile is split; if a floating window is focused, the most recent tile. Windows found when AeroSpace starts are arranged once they are all found: each workspace is split in two along its longer side, each half along its own longer side, and so on, so four windows on a landscape screen become four quadrants. A workspace that already has nested tiles, or only one or two windows, is left as it is. A tiling window dragged with the mouse stays in place in the tree until it's dropped. Dropped within 30% of a side of another tile, it splits that tile and takes the half on that side; dropped in the center, the two windows swap. Accordion containers still get a plain sibling. `enable-normalization-opposite-orientation-for-nested-containers` is ignored while this is on. |
| `follow-usable-screen-area` | AeroSpace lays out windows in each screen's usable area as it is now. Upstream keeps the usable area from when it started or the screens last changed, so it ignores a Dock that is shown, hidden, resized or moved to another screen until it restarts. With this key, every layout reads the usable area again, and a change to it, such as the Dock appearing, lays out the windows again. Apps that reserve space by keeping the Dock behind their own panel, such as Jetty with "reserve space for this palette", depend on this. |
| `hide-extra-monitors-in-menu-bar` | The menu bar shows only the workspaces listed in `persistent-workspaces` and the focused workspace. AeroSpace gives every monitor a workspace, and a monitor connected only now and then gets a new one, such as `6`; it is left out of the menu bar unless it's focused. |
| `keep-hidden-window-layout` | Windows of hidden apps and windows in macOS fullscreen keep their layout when AeroSpace restores its saved layout, for example after the screen was locked or the displays changed. Upstream puts these windows back as floating, so a tiling window comes back floating once its app is unhidden or it leaves fullscreen. With this key, it comes back tiling. |
| `relayout-after-window-opens` | AeroSpace lays out the windows again half a second after a window opens. Some apps animate a new window open and end the animation at their own size after AeroSpace has placed the window, without telling AeroSpace. Finder does this for a folder or disk opened from the desktop, and without this key the window keeps Finder's size until something else makes AeroSpace lay out again, such as moving the window. |
| `rerun-window-rules-on-reload` | Every config reload, by `reload-config`, the menu or `auto-reload-config`, runs the `on-window-detected` rules again for the windows already open, oldest first, as `aerospace run-callback on-window-detected --for-every-window` does, except that open windows stay on their workspace: the `move-node-to-workspace` and `move-node-to-monitor` commands of the rules are skipped, and the rest, such as `layout floating`, run. New or changed rules then apply without reopening the windows. The focus stays where it was. Rules with `if.during-aerospace-startup = true` don't match, and `exec-and-forget` commands in matching rules run again. |
| `restore-workspaces-after-restart` | AeroSpace remembers the workspace of every window and the focused workspace, and restores them when it starts again, for example after an update or a reinstall. Windows are recognized as long as the app that owns them keeps running; windows of apps started since then, and all windows after a reboot, are placed as usual. Only the workspaces are restored, not the arrangement of the tiles within them. The focused workspace keeps the layout from `default-root-container-layout`; without this key AeroSpace makes it an accordion when it holds more than 3 windows at startup. |

## Syncing with upstream

```sh
fork/sync.sh         # move main to upstream, rebase alberto, run ./test.sh
fork/sync.sh --push  # also push main and alberto to origin
```

The script stops on a rebase conflict. Git's `rerere` is enabled in this clone, so a conflict resolved once is resolved the same way on later rebases.

## Patches

Each commit on `alberto` either adds a fork feature or carries a fix from an upstream pull request. Upstream fixes are dropped once upstream merges them or an equivalent.

| Commit subject | Source | Config key | Drop when |
|---|---|---|---|
| Add fork build, sync scripts and docs | fork | | never |
| Skip empty MRU children when resolving workspace focus | upstream #2348 | | upstream merges it |
| Extract the native focus decision on window destruction | upstream #2389 | | upstream merges it |
| Natively focus the restored window when macOS moves focus to another workspace | upstream #2389 | | upstream merges it |
| Keep hidden apps hidden when a closed window hands over focus | fork | | upstream fixes #2079 or equivalent |
| layout: occlude corner-hidden windows to prevent off-workspace WindowServer compositing | upstream #2339 (first commit) | `cover-hide-corner` | upstream merges it |
| Park hidden windows at the screen edge behind the corner cover | fork | `cover-hide-corner` | never |
| Keep the MRU order when restoring the closed windows cache | upstream #2392 | | upstream merges it |
| Count only the window under the mouse down as dragged with the mouse | upstream #2393 | | upstream merges it |
| MenuBarLabel: render the label into a bitmap context | upstream #2411 | | upstream merges it |
| updateTrayText: don't publish unchanged values | upstream #2411 | | upstream merges it |
| Treat Finder progress window as a popup, similar to Quick Look panel | upstream #2418 | | upstream merges it |
| Treat Finder modal alerts as popups | upstream #2418 | | upstream merges it |
| Split the most recent tile along its longer side for new tiling windows | fork | `enable-longer-side-split` | never |
| Split the most recent tile of the destination for windows moved to another workspace | fork | `enable-longer-side-split` | never |
| Split or swap the tile a dragged tiling window is dropped on | upstream #2279 (idea), fork | `enable-longer-side-split` | never |
| Keep the focus when a window that is not focused closes | fork | | upstream fixes it |
| Keep upstream placement for windows found at startup | fork | `enable-longer-side-split` | never |
| Drop a native focus reading that went stale while the app answered | AeroSpace-Alpha 791f0b02 | | upstream fixes it |
| movedObs, cleanup: extract onWindowMoved | upstream #2410 | | upstream merges it |
| movedObs: don't refresh on AXMoved of windows hidden in corner | upstream #2410 | | upstream merges it |
| Drop the sponsor menu item and use tabular digits in the menu bar | fork | | never |
| Lay out the windows again after a window opens | fork | `relayout-after-window-opens` | upstream fixes it |
| Run the window rules again for open windows on config reload | fork | `rerun-window-rules-on-reload` | never |
| Drop "No stability guarantees" from the experimental UI settings menu | fork | | never |
| Keep open windows on their workspace when the window rules run again on reload | fork | `rerun-window-rules-on-reload` | never |
| Restore the workspaces of open windows after AeroSpace restarts | fork | `restore-workspaces-after-restart` | never |
| Follow changes of the usable screen area, such as the Dock appearing | fork | `follow-usable-screen-area` | upstream fixes it |
| Fail debug-windows instead of crashing when a window has no native window id | fork | | upstream fixes it |
| Park hidden windows in the corner away from the Dock | fork | `cover-hide-corner` | never |
| Keep the layout of hidden and fullscreen windows when the closed windows cache is restored | fork | `keep-hidden-window-layout` | upstream fixes it |
| Keep the configured layout of the focused workspace when AeroSpace restarts | fork | `restore-workspaces-after-restart` | never |
| Hide the workspaces of extra monitors in the menu bar | fork | `hide-extra-monitors-in-menu-bar` | never |
| Arrange the windows found at startup by splitting along the longer side | fork | `enable-longer-side-split` | never |
