#!/usr/bin/env bash

WALL_DIR="$HOME/Pictures/walls"
TRANS_FPS=144
CURSOR_POS=$(hyprctl cursorpos | sed 's/ //g')

# Check if wallpaper folder exists
[[ ! -d "$WALL_DIR" ]] && {
    echo "❌ Wallpaper folder not found: $WALL_DIR"
    exit 1
}

# Wallpaper -> HEX color mapping
declare -A WALL_COLORS
WALL_COLORS["cyberpnk-girl.png"]="FB1D94"
WALL_COLORS["anime-girl-jape.png"]="FB2A4E"
WALL_COLORS["gojo.png"]="30acff"
WALL_COLORS["akira.png"]="328cad"
WALL_COLORS["purple-girl.png"]="ab1cff"
WALL_COLORS["wall-girl.png"]="d22bff"
# Add more as needed

# Generate choices
choices=""
while IFS= read -r -d '' file; do
    filename=$(basename "$file")
    choices+="$filename\0icon\x1f$file\n"
done < <(find "$WALL_DIR" -type f \( -iname '*.jpg' -o -iname '*.png' \) -print0)

# Rofi selection
selected=$(echo -en "$choices" | rofi -dmenu \
    -theme-str 'element-icon { size: 50px; }' \
    -p "Choose Wallpaper:")

[[ -z "$selected" ]] && exit 0

wallpaper="$WALL_DIR/$selected"

# Set wallpaper
swww img "$wallpaper" \
    --transition-bezier '.43,1.19,1,.4' \
    --transition-type grow \
    --transition-duration 0.4 \
    --transition-fps "$TRANS_FPS" \
    --invert-y \
    --transition-pos "$CURSOR_POS"

# Set matching keyboard color
color_hex="${WALL_COLORS[$selected]}"
if [[ -n "$color_hex" ]]; then
    asusctl aura static -c "$color_hex"
else
    echo "⚠️ No color mapping found for $selected. Skipping lighting change."
fi
