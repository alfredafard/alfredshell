#!/usr/bin/env bash

MODE="${1:-region}"

# Always kill any existing dangling slurp or grim instances immediately
killall -9 slurp 2>/dev/null || true
killall -9 grim 2>/dev/null || true

RAW_DIR="${QS_SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
DIR="${RAW_DIR/#\~/$HOME}"
COPY_CLIP="${QS_SCREENSHOT_COPY:-1}"
ANNOTATE_TOOL="${QS_SCREENSHOT_TOOL:-none}"

mkdir -p "$DIR"
FILE="$DIR/$(date +%Y-%m-%d_%H-%M-%S).png"

if [ "$MODE" = "fullscreen" ]; then
    sleep 0.05
    if [ "$COPY_CLIP" = "1" ]; then
        grim - | tee "$FILE" | wl-copy --type image/png
    else
        grim "$FILE"
    fi
    notify-send -a "Screenshot" -i "$FILE" -h "string:image-path:$FILE" -h "string:x-file-path:$FILE" "Fullscreen Screenshot Saved" "Saved to $FILE" 2>/dev/null || true
elif [ "$MODE" = "region" ]; then
    GEOM=$(slurp < /dev/null)
    STATUS=$?
    if [ $STATUS -ne 0 ] || [ -z "$GEOM" ]; then
        exit 0
    fi
    if [ "$COPY_CLIP" = "1" ]; then
        grim -g "$GEOM" - | tee "$FILE" | wl-copy --type image/png
    else
        grim -g "$GEOM" "$FILE"
    fi
    notify-send -a "Screenshot" -i "$FILE" -h "string:image-path:$FILE" -h "string:x-file-path:$FILE" "Region Screenshot Saved" "Saved to $FILE" 2>/dev/null || true
fi

if [ -f "$FILE" ] && [ "$ANNOTATE_TOOL" = "swappy" ] && command -v swappy >/dev/null 2>&1; then
    nohup swappy -f "$FILE" >/dev/null 2>&1 &
elif [ -f "$FILE" ] && [ "$ANNOTATE_TOOL" = "satty" ] && command -v satty >/dev/null 2>&1; then
    nohup satty --filename "$FILE" --output-filename "$FILE" >/dev/null 2>&1 &
fi
