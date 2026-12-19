#!/usr/bin/env bash
# launch.sh — (re)start polybar for the xmonad session, one bar per monitor.
# The tray goes on the primary output's bar ("main") only; the others run "secondary".

CONFIG=~/.config/xmonad/polybar/config.ini
LOG=${XDG_RUNTIME_DIR:-/tmp}/polybar-xmonad.log

polybar-msg cmd quit >/dev/null 2>&1
killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.2; done

monitors=$(polybar --list-monitors)

# pin-workspaces needs xmonad's _NET_DESKTOP_VIEWPORT to know which workspace shows on which screen. xmonad.hs steps to
# the next screen and back at start, which publishes it; wait for it (at most 4 s) so every bar shows its own
# workspaces from the first second (riker, three screens, 2026-12-19). One screen: nothing to wait for, every workspace
# belongs to it (waiting there only delayed the bar by 4 s, Q, 2026-12-19).
if [ "$(printf '%s\n' "$monitors" | grep -c .)" -gt 1 ]; then
    for i in $(seq 1 20); do
        xprop -root _NET_DESKTOP_VIEWPORT 2>/dev/null | grep -q '= ' && break
        sleep 0.2
    done
fi
primary=$(awk '/\(primary\)/ { sub(":", "", $1); print $1; exit }' <<<"$monitors")
[ -n "$primary" ] || primary=$(awk 'NR == 1 { sub(":", "", $1); print $1 }' <<<"$monitors")
while read -r name _; do
    bar=secondary
    [ "${name%:}" = "$primary" ] && bar=main
    MONITOR=${name%:} polybar --reload -c "$CONFIG" "$bar" >>"$LOG" 2>&1 &
done <<<"$monitors"
