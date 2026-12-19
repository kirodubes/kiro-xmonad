# kiro-xmonad

The **xmonad** edition of Kiro: a dynamic tiling X11 desktop, configured in Haskell, with the same look, apps and
keybindings as the other Kiro tiling window managers.

## What it ships

- `~/.config/xmonad/xmonad.hs`: keys (the ohmychadwm set, SUPER as modifier), layouts (tall, wide, grid, monocle),
  gaps, borders, window rules, EWMH for the bar.
- `~/.config/xmonad/kiro-settings`: gap, border width and border colours, read at every start (no recompile).
- `~/.config/xmonad/autostart.sh`: tray applets, notifications, compositor, wallpaper, polybar.
- `~/.config/xmonad/polybar/`: the Kiro polybar, one bar per monitor, clickable workspaces.
- `~/.config/xmonad/keybindings.txt`: the cheatsheet behind Super+Ctrl+S.
- The **Kiro Xmonad** session: creates the config at login when it is missing and recompiles it after an xmonad,
  GHC or Haskell library upgrade.

## Install

```
sudo pacman -S kiro-xmonad
```

Then pick **Kiro Xmonad** in the login screen. The first login compiles the config and takes a few seconds longer.

<!-- KIRO-FUNDING-FOOTER:START — managed by Kiro-HQ/cascade-readme-footer.sh -->
## Help fund Kiro

Everything I build here stays free and open — always. If Kiro or any of these
tools have ever saved you time or taught you something, a small monthly
contribution helps keep the work going. Donations target break-even, nothing
more — the core always stays free for everyone.

- GitHub Sponsors: https://github.com/sponsors/erikdubois
- Patreon: https://www.patreon.com/c/kiroproject
- YouTube memberships: https://www.youtube.com/@ErikDubois/join
- Ko-fi: https://ko-fi.com/erikdubois
- PayPal: https://www.paypal.me/erikdubois
<!-- KIRO-FUNDING-FOOTER:END -->
