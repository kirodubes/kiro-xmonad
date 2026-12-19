#!/usr/bin/env bash
# launch.sh — (re)start polybar for the xmonad session, one bar per monitor.
# The tray goes on the primary output's bar ("main") only; the others run "secondary".

CONFIG=~/.config/xmonad/polybar/config.ini
LOG=${XDG_RUNTIME_DIR:-/tmp}/polybar-xmonad.log

polybar-msg cmd quit >/dev/null 2>&1
killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.2; done

# pin-workspaces needs xmonad's _NET_DESKTOP_VIEWPORT to know which workspace shows on which screen. At login xmonad
# has not written it yet (it does on the first screen change), and every bar then showed all or none of the workspaces
# (riker, three screens, 2026-12-19). Ask xmonad for its current workspace once, which makes it publish the property,
# and wait for it (at most 4 s).
for i in $(seq 1 20); do
    xprop -root _NET_DESKTOP_VIEWPORT 2>/dev/null | grep -q '= ' && break
    [ "$i" = 1 ] && xdotool set_desktop "$(xdotool get_desktop 2>/dev/null || echo 0)" 2>/dev/null
    sleep 0.2
done

monitors=$(polybar --list-monitors)
primary=$(awk '/\(primary\)/ { sub(":", "", $1); print $1; exit }' <<<"$monitors")
[ -n "$primary" ] || primary=$(awk 'NR == 1 { sub(":", "", $1); print $1 }' <<<"$monitors")
while read -r name _; do
    bar=secondary
    [ "${name%:}" = "$primary" ] && bar=main
    MONITOR=${name%:} polybar --reload -c "$CONFIG" "$bar" >>"$LOG" 2>&1 &
done <<<"$monitors"
