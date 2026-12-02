#!/usr/bin/env bash

WALL_DIR="$HOME/Pictures/walls"
TRANS_FPS=144
CURSOR_POS=$(hyprctl cursorpos | sed 's/ //g')

# Check if wallpaper folder exists
[[ ! -d "$WALL_DIR" ]] && {
    echo "❌ Wallpaper folder not found: $WALL_DIR"
    exit 1
}

# Wallpaper -> HEX color mapping (used first, fallback is auto-detect)
declare -A WALL_COLORS
WALL_COLORS["cyberpnk-girl.png"]="FB1D94"
WALL_COLORS["anime-girl-jape.png"]="FB2A4E"
WALL_COLORS["gojo.png"]="30acff"
WALL_COLORS["akira.png"]="328cad"
WALL_COLORS["purple-girl.png"]="ab1cff"
WALL_COLORS["wall-girl.png"]="d22bff"
WALL_COLORS["pink.png"]="C81D6E"
WALL_COLORS["hallo.png"]="f25000"
WALL_COLORS["flowers-white.png"]="8ca8ff"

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
# awww img --namespace $WAYLAND_DISPLAY "$wallpaper" \
#     --transition-bezier '.43,1.19,1,.4' \
#     --transition-type grow \
#     --transition-duration 0.4 \
#     --transition-fps "$TRANS_FPS" \
#     --invert-y \
#     --transition-pos "$CURSOR_POS"

awww img "$wallpaper" \
    --transition-bezier '.43,1.19,1,.4' \
    --transition-type grow \
    --transition-duration 0.4 \
    --transition-fps "$TRANS_FPS" \
    --invert-y \
    --transition-pos "$CURSOR_POS"

# Set matching keyboard color (predefined first, auto-detect fallback)
color_hex="${WALL_COLORS[$selected]}"
if [[ -n "$color_hex" ]]; then
    echo "ℹ️ Using predefined color #$color_hex for $selected"
else
    echo "ℹ️ No predefined color for $selected, auto-detecting..."
    color_hex=$(python3 -c '
import sys, colorsys
from PIL import Image
from collections import Counter
try:
    im = Image.open(sys.argv[1]).convert("RGB").resize((200, 200))
    colors = im.getcolors(40000)
    q = Counter()
    for cnt, rgb in colors:
        key = tuple((c // 16) * 16 for c in rgb)
        q[key] += cnt
    common = q.most_common(30)
    # Prefer vivid colors bright enough to see on a keyboard.
    candidates = []
    for rgb, cnt in common:
        r, g, b = (c / 255 for c in rgb)
        _, s, v = colorsys.rgb_to_hsv(r, g, b)
        if v >= 0.35:
            candidates.append((s, cnt, rgb))
    if candidates:
        # Highest saturation wins, count breaks ties.
        candidates.sort(key=lambda x: (x[0], x[1]), reverse=True)
        rgb = candidates[0][2]
    else:
        rgb = common[0][0]
    print("%02X%02X%02X" % rgb)
except Exception as e:
    print(f"auto-detect failed: {e}", file=sys.stderr)
' "$wallpaper")
fi

# Strip any leading # just in case
color_hex="${color_hex#\#}"
if [[ "$color_hex" =~ ^[0-9A-Fa-f]{6}$ ]]; then
    if asusctl aura effect static -c "$color_hex"; then
        echo "⌨️ Keyboard color set to #$color_hex for $selected"
    else
        echo "❌ Failed to set keyboard color to $color_hex"
        exit 1
    fi
else
    echo "⚠️ Could not detect color for $selected (got: '$color_hex'). Skipping lighting change."
fi

