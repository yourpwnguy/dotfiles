#!/bin/bash

PREV_WS_FILE="$HOME/.cache/hyprland_prev_workspace"

# Get current workspace
CURRENT_WS=$(hyprctl activeworkspace | grep -oP 'workspace ID \K[^ ]+')

# Read previous workspace
PREV_WS=$(cat "$PREV_WS_FILE" 2>/dev/null || echo "1")

# Switch to previous workspace if different
if [ "$PREV_WS" != "$CURRENT_WS" ]; then
    hyprctl dispatch workspace "$PREV_WS"
fi

# Update previous workspace to current
echo "$CURRENT_WS" > "$PREV_WS_FILE"
