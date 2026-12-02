#!/usr/bin/env bash
#
# Emit the Waybar JSON for the live download and upload rate.
#
# Waybar starts a fresh process for every interval, so the previous byte
# counters have to survive between runs. We keep them in a small file under
# $XDG_RUNTIME_DIR and divide the counter delta by the real time that passed
# between the two samples. That is why the numbers stay correct even when
# Waybar gets delayed or the session is busy: we measure the interval instead
# of assuming it was exactly one second.
#
# Why not ifstat? It takes its own one second sample, which would block the
# module for the whole interval. Reading the kernel counters is instant.
#
# Keep the icon one space from its number. Each rate is padded to the same
# six character width on the far right, after the unit, so the icons and the
# module width never move while the icon to number gap stays tight.

set -euo pipefail
export LC_ALL=C

# A missing XDG_RUNTIME_DIR only happens in odd login setups. Falling back to
# a per-user temp directory keeps the module working there too.
runtime_dir="${XDG_RUNTIME_DIR:-/tmp/waybar-network-speed-$UID}"
state_dir="$runtime_dir/waybar-network-speed"
state_file="$state_dir/state"

# The active interface is the one carrying the default route. That is the
# interface the user thinks of as "the network", and it also does the right
# thing for VPNs: the tunnel owns the default route, so its counters show the
# traffic that actually left the machine.
default_interface() {
	ip route show default 2> /dev/null | awk '
		$1 == "default" {
			for (i = 2; i <= NF; i++) {
				if ($i == "dev") {
					print $(i + 1)
					exit
				}
			}
		}
	'
}

# Print a fixed six character rate string. Padding goes after the unit, never
# between the icon and the number, so the tight gap stays put and the next
# icon always starts at the same place.
format_rate() {
	awk -v bps="$1" 'BEGIN {
		split("B K M G T", units, " ")
		i = 1
		while (bps >= 999.5 && i < 5) {
			bps /= 1000
			i++
		}
		if (bps < 9.95) {
			rate = sprintf("%.1f%s/s", bps, units[i])
		} else {
			rate = sprintf("%.0f%s/s", bps, units[i])
		}
		printf "%-6s\n", rate
	}'
}

# Human readable rates for the tooltip, where width does not matter.
format_rate_long() {
	awk -v bps="$1" 'BEGIN {
		split("B K M G T", units, " ")
		i = 1
		while (bps >= 1000 && i < 5) {
			bps /= 1000
			i++
		}
		if (i == 1) {
			printf "%.0f B/s", bps
		} else {
			printf "%.1f %sB/s", bps, units[i]
		}
	}'
}

# Totals use 1024 based units, like the memory module does.
format_bytes() {
	awk -v bytes="$1" 'BEGIN {
		split("B KiB MiB GiB TiB", units, " ")
		i = 1
		while (bytes >= 1024 && i < 5) {
			bytes /= 1024
			i++
		}
		if (i == 1) {
			printf "%.0f %s", bytes, units[i]
		} else {
			printf "%.1f %s", bytes, units[i]
		}
	}'
}

interface=""
if command -v ip > /dev/null 2>&1; then
	interface=$(default_interface || true)
fi

rx=0
tx=0
if [[ -n $interface ]]; then
	rx=$(cat "/sys/class/net/$interface/statistics/rx_bytes" 2> /dev/null || true)
	tx=$(cat "/sys/class/net/$interface/statistics/tx_bytes" 2> /dev/null || true)
	# An interface can disappear between the route lookup and the counter
	# read. Treat that exactly like a disconnect instead of printing garbage.
	if [[ ! $rx =~ ^[0-9]+$ || ! $tx =~ ^[0-9]+$ ]]; then
		interface=""
	fi
fi

now=$(date +%s%N)

previous_interface=""
previous_stamp=0
previous_rx=0
previous_tx=0
if [[ -r $state_file ]]; then
	IFS=$'\t' read -r previous_interface previous_stamp previous_rx previous_tx < "$state_file" || true
fi
[[ $previous_stamp =~ ^[0-9]+$ ]] || previous_stamp=0
[[ $previous_rx =~ ^[0-9]+$ ]] || previous_rx=0
[[ $previous_tx =~ ^[0-9]+$ ]] || previous_tx=0

# Save this sample for the next run. A plain write is enough here: one Waybar
# process owns this module, so there is no second writer to race with.
if [[ -n $interface ]]; then
	mkdir -p -m 0700 "$state_dir" 2> /dev/null || true
	printf '%s\t%s\t%s\t%s\n' "$interface" "$now" "$rx" "$tx" > "$state_file" 2> /dev/null || true
else
	rm -f "$state_file" 2> /dev/null || true
fi

down_bps=0
up_bps=0
# The counter comparisons guard against interface changes, suspend/resume
# clock jumps, and the counters being reset by a driver reload. In all of
# those cases the only honest answer for this one sample is zero.
if [[ -n $interface && $previous_interface == "$interface" && $previous_stamp -gt 0 && $now -gt $previous_stamp && $rx -ge $previous_rx && $tx -ge $previous_tx ]]; then
	read -r down_bps up_bps < <(awk \
		-v drx="$((rx - previous_rx))" \
		-v dtx="$((tx - previous_tx))" \
		-v dns="$((now - previous_stamp))" \
		'BEGIN {
			printf "%.0f %.0f\n", drx * 1000000000 / dns, dtx * 1000000000 / dns
		}')
fi
[[ $down_bps =~ ^[0-9]+$ ]] || down_bps=0
[[ $up_bps =~ ^[0-9]+$ ]] || up_bps=0

down_rate=$(format_rate "$down_bps")
up_rate=$(format_rate "$up_bps")

# Every rate is exactly six characters, so this text has a fixed width. The
# only slack is the one trailing pad inside a two digit rate, which lands
# after the unit and never moves the icons.
text="󰇚 ${down_rate}  󰕒 ${up_rate}"

if [[ -z $interface ]]; then
	tooltip="No active connection"
	class="disconnected"
else
	# Waybar wants carriage returns, not newlines, between tooltip lines.
	tooltip="<b>Interface</b>: $interface\r<b>Download</b>: $(format_rate_long "$down_bps")\r<b>Upload</b>: $(format_rate_long "$up_bps")\r<b>Received</b>: $(format_bytes "$rx")\r<b>Sent</b>: $(format_bytes "$tx")"
	class="connected"
fi

printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$text" "$tooltip" "$class"
