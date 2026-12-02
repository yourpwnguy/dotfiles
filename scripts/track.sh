#!/bin/bash

PREV_WS_FILE="$HOME/.cache/hyprland_prev_workspace"
mkdir -p "$HOME/.cache"

# Initialize previous workspace file if it doesn't exist
[ ! -f "$PREV_WS_FILE" ] && echo "1" > "$PREV_WS_FILE"

# Listen to Hyprland socket for workspace changes
socat -u UNIX-CONNECT:/tmp/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock - | while read -r line; do
    if [[ $line == workspacev2* ]]; then
        NEW_WS=$(echo "$line" | grep -oP 'workspacev2>>\K[^,]+')
        CURRENT_WS=$(cat "$PREV_WS_FILE")
        if [ "$NEW_WS" != "$CURRENT_WS" ]; then
            echo "$CURRENT_WS" > "$PREV_WS_FILE"
        fi
    fi
done
