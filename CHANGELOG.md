# Changelog

## 2026.12.26

### Super + Ctrl + Shift + V: Virtual Machine Tweak Tool

- **What Changed:** Super + Ctrl + Shift + V opens the Virtual Machine Tweak Tool (Erik), next to G for the Gaming Tweak Tool, the same key on every Kiro
  desktop. With Virtual Machine Tweak Tool Premium installed it opens Premium.
- **Technical Details:** the key was free here. New users get it; existing users keep their own configuration.
- **Files Modified:** `keybindings.txt`, `xmonad.hs`, `CHANGELOG.md`

## 2026.12.20

### What Changed
- **Workspaces per screen hook:** a `screens = 1 1 1 2 2 2 3 3 3` line in `kiro-settings` gives each workspace its own
  screen (1 = the leftmost, 0 = any). Super+N then shows that workspace on its screen and focuses it, Super+Shift+N
  carries the window there. Without the line (the default) the keys work exactly as before. The TWM Tweak Tool's
  Premium app writes the line, like the other kiro-settings keys.
- **Super+Ctrl+Shift+G opens the Gaming Tweak Tool.** The key runs `gaming-tweak-tool`; when the paid Premium is installed the same command opens Premium. It sits next to Super+Ctrl+S (kiro-keybindings) and is listed in the keybindings cheatsheet.

### Technical Details
- `Settings` got `homes :: [Int]` (`ints "screens"`, empty by default). `workspaceKeys` takes the list: a workspace
  with a screen goes through `goTo` (`getScreen def (P n)` from PhysicalScreens, screens ordered left to right, a
  screen number beyond the connected ones = the first; then `viewOnScreen` from XMonad.Actions.OnScreen). Unpinned
  workspaces keep `W.greedyView` / `W.shift`.
- Tested on a QEMU VM with three xrandr monitors: compiles with xmonad 0.18.1 / contrib 0.18.2; Super+1..9 each land
  on their own screen, Super+Shift+2 carries the window; with the line removed the keys behave as before.
- Added in the same syntax as the existing `kiro-keybindings` (Super+Ctrl+S) binding, directly after it; no existing Super+Ctrl+Shift+G binding was present. Cheatsheet line: `super + ctrl + shift + g  gaming-tweak-tool (Steam, GameMode, game tweaks)`.

### Files Modified
- `etc/skel/.config/xmonad/xmonad.hs`, `CLAUDE.md`, `CHANGELOG.md`
- `etc/skel/.config/xmonad/keybindings.txt`, `etc/skel/.config/xmonad/xmonad.hs`

## 2026.12.19

### What Changed
- Initial config package: the xmonad edition of Kiro, with the same look, apps and keybindings as the other Kiro
  tiling WMs (ohmychadwm key set, polybar, rofi, fastcompmgr, Variety, archlinux-logout).
- **Updates no longer break xmonad** (Erik: "xmonad can break because of updates"): after pacman updates xmonad,
  ghc or a Haskell library, every user's config is recompiled at once; Super+Shift+R now recompiles before it
  restarts and does not restart when the config does not compile.
- Break-tested on a fresh kirotux-xmonad VM: downgrade without the hook breaks the binary and the login repairs it;
  with the hook an update recompiles while the session runs; a broken xmonad.hs never fails pacman or a restart.
- Tested on a VM (Belgian layout): login 2.9 s incl. the first compile, bar workspaces via EWMH, tray, AZERTY
  workspace keys, `kiro-settings` gap change + restart, Super+Ctrl+S cheatsheet.

- **Settings hooks for the TWM tools:** `kiro-settings` also holds `focus_follows_mouse`, `smart_borders` (no gaps and
  no border with one window; off by default, like herbstluftwm), `terminal` and `file_manager` (used by every terminal and
  file manager key), and a new `kiro-rules` file places apps (`WM_CLASS | workspace | tile/float/centre`). Both are read
  at start, so the TWM Tweak Tool and Premium change them with `xmonad --restart`, no recompile.

- **App rules follow the app**: a `kiro-rules` line moves the window to its workspace and shows that workspace, like
  the other Kiro TWMs' rules. **Workspace labels** come from `icon-N = name;label` lines in the polybar module (shown
  as `%icon%`, numbers by default), so Premium's Workspace labels changes the labels and never the names.

- **Gap and "no gaps with one window" change at once** from the TWM tools: `xmonad --restart` keeps every workspace's
  layout, and those two live in the layout, so they only showed after a new login (Premium VM round). The tools now
  leave `~/.cache/xmonad/kiro-reset-layouts` before the restart; xmonad.hs then rebuilds every workspace's layout from
  kiro-settings and deletes the marker. Super+Shift+R keeps your layouts (no marker). Proven in a VM session: gap 6→20
  moves the window from x 12 to 40 without a login; a plain restart keeps a changed layout, a tool restart rebuilds it.
- **pavucontrol floats again:** its WM_CLASS is lowercase now. Every class rule, `kiro-rules` too, ignores case.

- **Three-screen fixes from the riker release test** (Erik: fix, test, then rebuild): (1) right after login every bar
  showed its own screen's workspaces only after the first screen change: xmonad now steps to the next screen and back at
  start, which publishes `_NET_DESKTOP_VIEWPORT` (polybar's pin-workspaces), and `polybar/launch.sh` waits for it (4 s
  max); (2) Super+, / Super+. and Super+Shift+Left/Right go by position, left to right (PhysicalScreens neighbours),
  not by xmonad's screen numbers (riker: middle, left, right); (3) Super+drag moves a window to another screen too and a
  tiled window stays tiled where it is dropped (Erik: "they should tile and not float"), a floating one stays floating;
  (4) the Plank dock stays above every window (Erik: "dock comes before everything else"): the logHook raises Plank
  after every change. All four proven on riker (RTX 2060, three screens) before the respin. Depends: xdotool,
  xorg-xprop.

- **One screen: the bar is there at once again.** `polybar/launch.sh` waits for the viewport only with more than one
  monitor; with one screen xmonad has nothing to step to, so the wait ran its full 4 s at every login (Q, respin test).
  Proven: picard (one screen) launch.sh returns at once, riker (three) starts all three bars.

### Technical Details
- xmonad 0.18.1 + xmonad-contrib 0.18.2 from Arch `extra`; the config compiles with plain `ghc` via
  `xmonad --recompile` (tested in a clean build chroot).
- `kiro-settings` (key = value) is read in `main` before `xmonad` starts, so a tool can change gap, border width and
  colours and run `xmonad --restart` without recompiling. Hook for kiro-twm-tweak-tool and the Premium app.
- Bar workspaces come from EWMH (`ewmh` + polybar `internal/xworkspaces`), no helper script.
- `kiro-xmonad-session` recompiles when `~/.cache/xmonad/xmonad-x86_64-linux` is missing or `ldd` finds one of its
  libraries missing (xmonad only recompiles on its own when xmonad.hs changed). Not by file dates: pacman keeps a
  package's build date on its files, so an update can look older than the user's binary (found in the break test).
- The upstream `xmonad.desktop` is hidden by a pacman hook, as kiro-hlwm does for herbstluftwm.
- Workspace keys switch to the AZERTY number row on a Belgian layout (`setxkbmap -query`).
- `kiro-xmonad-recompile.hook` (Type = Package: xmonad, xmonad-contrib, ghc, ghc-libs, haskell-*) runs
  `kiro-xmonad-recompile-all`: `xmonad --recompile` as each user (uid 1000-59999) with an xmonad.hs, XDG vars unset,
  `timeout 300`, never fails the transaction. A running session keeps the old libraries mapped, so it is safe.

### Files Modified
- all files (new repo); later: `usr/share/libalpm/hooks/kiro-xmonad-recompile.hook`,
  `usr/bin/kiro-xmonad-recompile-all`, `xmonad.hs`, `keybindings.txt`
