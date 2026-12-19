# Changelog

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
