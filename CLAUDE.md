# CLAUDE.md

This file provides guidance to Claude Code when working with **kiro-xmonad**.

## What this project is

The **xmonad** edition of Kiro, a dynamic tiling X11 desktop. Ships as `kiro-xmonad` from the Nemesis repo; the
config is copied from `/etc/skel/.config/xmonad/` to `~/.config/xmonad/` (skel, or `kiro-seed-config` at login).
Research and decisions: `Kiro-HQ/Docs/study-of-xmonad.md`.

## Design decisions

| Dimension | Decision |
|---|---|
| **Family / config model** | Config-file, but **compiled**: `xmonad.hs` (Haskell) is compiled per user into `~/.cache/xmonad/xmonad-x86_64-linux` by `xmonad --recompile` (plain ghc, no stack/cabal). The package is copy-only, `arch=any`. |
| **Settings hooks** | `kiro-settings` (gap, border_width, focused_border, normal_border, focus_follows_mouse, smart_borders, terminal, file_manager, screens = per-workspace screen, 1 = leftmost, 0 = any) and `kiro-rules` (`WM_CLASS \| workspace \| tile/float/centre`) are read at start-up; a change needs only `xmonad --restart`. kiro-twm-tweak-tool and kiro-twm-tweak-tool-premium write these files, never xmonad.hs. |
| **Session** | `kiro-xmonad.desktop` → `kiro-xmonad-session` (seed config, recompile when stale, `DESKTOP_SESSION=xmonad`, `exec xmonad`). Upstream `xmonad.desktop` hidden by a pacman hook. |
| **Autostart** | `startupHook` → `spawnOnce autostart.sh` (once per login, not on restart). AUTOSTART_TEMPLATE body. |
| **Bar** | polybar in `polybar/`, workspaces via EWMH (`internal/xworkspaces`). |
| **Keybindings** | ohmychadwm master set, SUPER (Mod4). QWERTY default, AZERTY number row on a `be` layout. |
| **Launcher / notify / compositor / lock** | rofi (leftwm launcher2 theme) · xfce4-notifyd · fastcompmgr · betterlockscreen |
| **Logout** | archlinux-logout `pkill xmonad`; quit key Ctrl+Alt+Shift+Delete. |

## Gotchas

- **The process name is `xmonad-x86_64-l`** (the compiled binary, cut to 15 characters), not `xmonad`. `pgrep -x`
  checks must use that; kiro-keybindings' WM_MAP has it.
- **Recompile after Haskell upgrades**: xmonad only recompiles by itself when xmonad.hs changed; an old binary
  whose Haskell libraries were updated does not start. Three layers: `kiro-xmonad-recompile.hook` recompiles every
  user's config after the update, the session script recompiles at login when `ldd` finds a library of the binary
  missing (never compare file dates: pacman keeps the package build date), and Super+Shift+R recompiles before it
  restarts (no restart when it fails).
- **A compile error** keeps the old binary running and shows the error in xmessage (`xorg-xmessage` is a depend).
- **Test a change** with `xmonad --recompile` before restarting; on a machine without ghc, use the build chroot.
- Key names in `myKeys` are EZConfig strings; the workspace keys use keysyms (`additionalKeys`) for AZERTY.
- Keep `keybindings.txt` in lockstep with `myKeys` (131 chords on 2026-12-19, no duplicates).

## Key files

| Task | File |
|---|---|
| Keys, layouts, rules | `etc/skel/.config/xmonad/xmonad.hs` |
| Gap, border, colours, focus, terminal | `etc/skel/.config/xmonad/kiro-settings` |
| App placement rules | `etc/skel/.config/xmonad/kiro-rules` |
| Autostart apps | `etc/skel/.config/xmonad/autostart.sh` |
| Status bar | `etc/skel/.config/xmonad/polybar/config.ini` |
| Cheatsheet | `etc/skel/.config/xmonad/keybindings.txt` |

## Packaging note

`etc/skel/` maps to `/etc/skel/`, `usr/` to `/usr/`. Recipe: `~/KIRO-PKG-BUILD-APPS/kiro-xmonad/`. Rebuild via
`flow-kiro-xmonad`.
