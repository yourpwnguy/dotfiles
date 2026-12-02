#!/usr/bin/env bash
#
# hypr-gamemode.sh - strip compositor eye candy while a game is running.
#
# This is the Layer 2 helper that GameMode calls from its [custom] hooks.
# It is deliberately small: it snapshots the exact runtime values of a few
# Hyprland options, changes them, and puts the snapshot back when the game
# exits. That means a temporary "hyprctl keyword" tweak you made before the
# game is not lost when the game closes.
#
# Usage:
#   hypr-gamemode.sh start     # disable effects, save previous values
#   hypr-gamemode.sh stop      # restore saved values
#   hypr-gamemode.sh toggle    # start or stop, for a keybind
#   hypr-gamemode.sh status    # show whether the toggle is active
#
# Optional environment variables:
#   HYPR_GAMEMODE_TEARING=1    # also set general:allow_tearing while gaming
#   HYPR_GAMEMODE_NOTIFY=1     # desktop notification on start/stop
#
# Tearing is off by default. It only has an effect for a matching window
# that is fullscreen and alone on its monitor, and it is experimental. The
# matching "immediate" window rule lives in windowrules.conf.
#
# This version targets a hyprlang config. Hyprland 0.56.2 on this machine
# reports "configProvider: hyprlang", and "hyprctl eval" refuses to run in
# that mode. If you migrate to a hyprland.lua config later, the backend
# below has to be changed to "hyprctl eval" and the hl.config API.

set -euo pipefail

readonly HYPRCTL="${HYPRCTL:-hyprctl}"
readonly STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/hypr-gamemode-${UID}"
readonly STATE_FILE="${STATE_DIR}/state.tsv"
readonly LOCK_FILE="${STATE_DIR}/lock"

# These are the options we touch. Keep the list in sync with apply_game_mode().
# They are all cheap to change at runtime.
readonly OPTIONS=(
  animations:enabled
  decoration:blur:enabled
  decoration:shadow:enabled
  general:gaps_in
  general:gaps_out
  decoration:rounding
  general:allow_tearing
)

log() {
  printf '%s\n' "hypr-gamemode: $*" >&2
}

notify() {
  if [[ "${HYPR_GAMEMODE_NOTIFY:-0}" == "1" ]] && command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Hyprland" "Game mode" "$1" >/dev/null 2>&1 || true
  fi
}

require_hyprland() {
  if ! command -v "$HYPRCTL" >/dev/null 2>&1; then
    log "hyprctl not found"
    exit 1
  fi

  # A systemd user service normally inherits HYPRLAND_INSTANCE_SIGNATURE,
  # but a service started very early, or a manually launched daemon, might
  # not. hyprctl instances works without the signature, so use its first
  # running instance as a fallback. If there really are several sessions,
  # the caller should set HYPRLAND_INSTANCE_SIGNATURE explicitly.
  if ! "$HYPRCTL" version >/dev/null 2>&1; then
    local signature
    signature=$("$HYPRCTL" instances 2>/dev/null | awk '/^instance / {sub(/:$/, "", $2); print $2; exit}')
    if [[ -n "$signature" ]]; then
      export HYPRLAND_INSTANCE_SIGNATURE="$signature"
    fi
  fi

  if ! "$HYPRCTL" version >/dev/null 2>&1; then
    log "cannot talk to the running Hyprland instance"
    exit 1
  fi

  # The keyword API only exists for hyprlang configs. On a Lua config,
  # hyprctl eval is the supported path, and this script should be rewritten
  # to use hl.config instead of guessing.
  local provider
  provider=$("$HYPRCTL" systeminfo | awk -F': ' '/configProvider:/ {print $2; exit}')
  if [[ "$provider" != "hyprlang" ]]; then
    log "configProvider is '${provider:-unknown}', not 'hyprlang'."
    log "This script uses hyprctl keyword, which is the hyprlang backend."
    log "For a Lua config, use hl.config via hyprctl eval instead."
    exit 1
  fi
}

# Read one option as a plain value that can be fed back to hyprctl keyword.
# hyprctl -j returns different keys depending on the option type.
read_option() {
  local option="$1" json
  json=$("$HYPRCTL" -j getoption "$option")
  jq -er '
    if has("int") then (.int | tostring)
    elif has("float") then (.float | tostring)
    elif has("str") then .str
    elif has("custom") then .custom
    else error("no value field")
    end
  ' <<<"$json"
}

write_snapshot() {
  local tmp option value
  tmp=$(mktemp "${STATE_DIR}/state.XXXXXX")
  # Make the snapshot readable only by us. Values are not secrets, but there
  # is no reason to expose the user's desktop configuration to other users.
  chmod 600 "$tmp"
  for option in "${OPTIONS[@]}"; do
    value=$(read_option "$option")
    printf '%s\t%s\n' "$option" "$value" >>"$tmp"
  done
  mv -f "$tmp" "$STATE_FILE"
}

apply_keyword() {
  local option="$1" value="$2"
  if ! "$HYPRCTL" keyword "$option" "$value" >/dev/null; then
    log "failed to set ${option}=${value}"
    return 1
  fi
}

apply_game_mode() {
  local tearing="${HYPR_GAMEMODE_TEARING:-0}"
  case "$tearing" in
    0|1) ;;
    *) log "HYPR_GAMEMODE_TEARING must be 0 or 1"; return 2 ;;
  esac

  # One call per keyword keeps error handling simple. This runs twice per
  # game, so the small number of round trips is not worth optimizing.
  # Each call is checked explicitly because a bare failure inside a
  # function used in an "if" would otherwise be masked by Bash.
  apply_keyword animations:enabled 0 || return 1
  apply_keyword decoration:blur:enabled 0 || return 1
  apply_keyword decoration:shadow:enabled 0 || return 1
  apply_keyword general:gaps_in 0 || return 1
  apply_keyword general:gaps_out 0 || return 1
  apply_keyword decoration:rounding 0 || return 1
  apply_keyword general:allow_tearing "$tearing" || return 1
}

restore_game_mode() {
  local option value failed=0
  while IFS=$'\t' read -r option value; do
    if ! "$HYPRCTL" keyword "$option" "$value" >/dev/null; then
      log "failed to restore ${option}=${value}"
      failed=1
    fi
  done <"$STATE_FILE"

  if (( failed )); then
    # Reloading is the documented fallback and is acceptable here. It does
    # discard any unsaved runtime keywords, but that is better than leaving
    # blur and animations disabled after a game exits.
    log "restore was incomplete, reloading the Hyprland config"
    "$HYPRCTL" reload >/dev/null
  fi
}

start_game_mode() {
  if [[ -f "$STATE_FILE" ]]; then
    log "already active, leaving existing snapshot alone"
    return 0
  fi
  write_snapshot
  if ! apply_game_mode; then
    log "failed to apply game mode, restoring"
    restore_game_mode || true
    rm -f "$STATE_FILE"
    exit 1
  fi
  log "enabled"
  notify "Compositor effects off"
}

stop_game_mode() {
  if [[ ! -f "$STATE_FILE" ]]; then
    log "not active, nothing to restore"
    return 0
  fi
  restore_game_mode
  rm -f "$STATE_FILE"
  log "disabled"
  notify "Compositor effects restored"
}

status_game_mode() {
  if [[ -f "$STATE_FILE" ]]; then
    printf 'active\n'
  else
    printf 'inactive\n'
  fi
}

usage() {
  printf 'Usage: %s {start|stop|toggle|status}\n' "${0##*/}" >&2
}

main() {
  local action="${1:-}"
  mkdir -p "$STATE_DIR"
  chmod 700 "$STATE_DIR"

  # GameMode can fire start and stop close together. Take a lock so two
  # invocations cannot interleave a snapshot with a restore.
  exec 9>"$LOCK_FILE"
  flock -w 10 9 || {
    log "another instance is holding the lock"
    exit 1
  }

  require_hyprland

  case "$action" in
    start) start_game_mode ;;
    stop) stop_game_mode ;;
    toggle)
      if [[ -f "$STATE_FILE" ]]; then
        stop_game_mode
      else
        start_game_mode
      fi
      ;;
    status) status_game_mode ;;
    *)
      usage
      exit 2
      ;;
  esac
}

main "$@"
