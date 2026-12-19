# Changelog

## 2026.12.19

### What Changed
- Initial config package: the xmonad edition of Kiro, with the same look, apps and keybindings as the other Kiro
  tiling WMs (ohmychadwm key set, polybar, rofi, fastcompmgr, Variety, archlinux-logout).

### Technical Details
- xmonad 0.18.1 + xmonad-contrib 0.18.2 from Arch `extra`; the config compiles with plain `ghc` via
  `xmonad --recompile` (tested in a clean build chroot).
- `kiro-settings` (key = value) is read in `main` before `xmonad` starts, so a tool can change gap, border width and
  colours and run `xmonad --restart` without recompiling. Hook for kiro-twm-tweak-tool and the Premium app.
- Bar workspaces come from EWMH (`ewmh` + polybar `internal/xworkspaces`), no helper script.
- `kiro-xmonad-session` recompiles when `/usr/bin/xmonad` or any `/usr/lib/ghc-*/lib/package.conf.d` entry is newer
  than `~/.cache/xmonad/xmonad-x86_64-linux` (xmonad only recompiles on its own when xmonad.hs changed).
- The upstream `xmonad.desktop` is hidden by a pacman hook, as kiro-hlwm does for herbstluftwm.
- Workspace keys switch to the AZERTY number row on a Belgian layout (`setxkbmap -query`).

### Files Modified
- all files (new repo)
