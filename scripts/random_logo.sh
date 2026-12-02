#!/bin/bash

# Directory containing your character images
CHAR_DIR="$HOME/Pictures/fastfetch_imgs"

# Pick a random image from the directory
RANDOM_IMG=$(find "$CHAR_DIR" -type f \( -name "*.png" -o -name "*.jpg" -o -name "*.webp" \) | shuf -n 1)

# Run fastfetch with the random image
fastfetch --logo "$RANDOM_IMG" --logo-type kitty-icat --logo-height 40 --logo-width 40 --logo-padding-top 2 --logo-padding-left 5 --logo-padding-right 15
