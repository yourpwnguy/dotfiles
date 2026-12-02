#!/bin/bash

# We use a temporary file to keep track of the current state
STATE_FILE="/tmp/hypr_layout_state"

# Default to max screen if the file doesn't exist
if [ ! -f "$STATE_FILE" ]; then
    echo "max" > "$STATE_FILE"
fi

STATE=$(cat "$STATE_FILE")

if [ "$STATE" = "max" ]; then
    # -- SWITCH TO AESTHETIC MODE --
    hyprctl keyword general:gaps_in 3
    hyprctl keyword general:gaps_out 10
    hyprctl keyword general:border_size 0
    
    hyprctl keyword decoration:rounding 0
    hyprctl keyword decoration:rounding_power 0
    hyprctl keyword decoration:shadow:enabled false
    
    # Optional: Send a desktop notification
    notify-send "Hyprland" "Aesthetic Mode Enabled"
    
    echo "aesthetic" > "$STATE_FILE"
else
    # -- SWITCH TO MAX SCREEN MODE --
    hyprctl keyword general:gaps_in 0
    hyprctl keyword general:gaps_out 0
    hyprctl keyword general:border_size 0
    
    hyprctl keyword decoration:rounding 0
    hyprctl keyword decoration:rounding_power 0
    hyprctl keyword decoration:shadow:enabled false
    
    # Optional: Send a desktop notification
    notify-send "Hyprland" "Max Screen Mode Enabled"
    
    echo "max" > "$STATE_FILE"
fi
