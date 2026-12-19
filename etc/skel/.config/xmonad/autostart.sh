#!/usr/bin/env bash
# =============================================================================
# autostart.sh — xmonad session apps (Kiro edition, AUTOSTART_TEMPLATE body)
#
# xmonad.hs starts this once per login (spawnOnce), not on Super+Shift+R.
# To autostart your own apps, add:  run "your-app"
# To stop an autostart entry, comment it out with #
# =============================================================================

# run() — start a program only if it is not already running.
run() {
  if ! pgrep -x "$(basename "$1" | head -c 15)" >/dev/null; then
    "$@" &
  fi
}

# ── Default home folders ──────────────────────────────────────────────────────
command -v xdg-user-dirs-update >/dev/null 2>&1 && xdg-user-dirs-update

# ── Monitor layout ────────────────────────────────────────────────────────────
# Generate your layout with arandr, save it to ~/.screenlayout/<username>.sh
# Uncomment the xrandr line below if you are running inside VirtualBox.
#run xrandr --output Virtual-1 --primary --mode 1920x1080 --pos 0x0 --rotate normal
[ -f "$HOME/.screenlayout/$(whoami).sh" ] && sh "$HOME/.screenlayout/$(whoami).sh"

# ── System tray applets ───────────────────────────────────────────────────────
run nm-applet
run pamac-tray
run xfce4-power-manager
run blueberry-tray
run /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1

# Live ISO only: start the installer (bootmnt exists only in the live session). After the polkit agent,
# because calamares_polkit asks for the password through pkexec.
sh -c '[ -d /run/archiso/bootmnt ] && ! pgrep -x calamares >/dev/null && calamares_polkit -d -style kvantum' &
# Bottom right, so notifications don't cover the bar's clock; a place the user picked stays.
xfconf-query -c xfce4-notifyd -p /notify-location >/dev/null 2>&1 \
    || xfconf-query -c xfce4-notifyd -p /notify-location -n -t string -s bottom-right
run /usr/lib/xfce4/notifyd/xfce4-notifyd

# ── Compositor ────────────────────────────────────────────────────────────────
# fastcompmgr is the lightweight default; toggle with super+g.
run fastcompmgr -c -C   # -C: no shadow on the dock (line across the wallpaper)

# ── Keyboard ──────────────────────────────────────────────────────────────────
run numlockx on
# xmonad binds its own keys (xmonad.hs): no sxhkd.

# ── Wallpaper ─────────────────────────────────────────────────────────────────
# Restore the last feh wallpaper, else the Kiro wallpaper; a stale .fehbg from Variety falls back too.
{ [ -f "$HOME/.fehbg" ] && sh "$HOME/.fehbg"; } \
    || feh --bg-fill /usr/share/backgrounds/kiro/kiro-wallpaper.jpg &

# ── Status bar ────────────────────────────────────────────────────────────────
~/.config/xmonad/polybar/launch.sh &
