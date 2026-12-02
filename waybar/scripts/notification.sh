#!/usr/bin/env bash
#
# Emit the Waybar JSON for the Dunst notification bell.
#
# This only reads counters from Dunst. It never changes the daemon state, and
# it stays silent if dunstctl is missing so the bar keeps working on a system
# without Dunst.
#
# "Active" means popups currently on screen plus anything Dunst is holding
# back (waiting), for example while notifications are paused. History is the
# saved list the panel shows.

set -euo pipefail

if ! command -v dunstctl > /dev/null 2>&1; then
	printf '{"text":"󰂜","tooltip":"Dunst is not installed","class":"none"}\n'
	exit 0
fi

displayed=$(dunstctl count displayed 2> /dev/null || echo 0)
waiting=$(dunstctl count waiting 2> /dev/null || echo 0)
history=$(dunstctl count history 2> /dev/null || echo 0)

# Dunst should always return a number here, but an old or broken dunstctl
# must not turn the module into a JSON error in Waybar's log.
[[ $displayed =~ ^[0-9]+$ ]] || displayed=0
[[ $waiting =~ ^[0-9]+$ ]] || waiting=0
[[ $history =~ ^[0-9]+$ ]] || history=0

active=$((displayed + waiting))

if ((active > 0)); then
	icon='󰂚'
	class='notification'
	if ((active == 1)); then
		tooltip='1 active notification'
	else
		tooltip="$active active notifications"
	fi
	((history > 0)) && tooltip+=", $history in history"
else
	icon='󰂜'
	class='none'
	if ((history > 0)); then
		tooltip="$history in history"
	else
		tooltip='No notifications'
	fi
fi

printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$icon" "$tooltip" "$class"
