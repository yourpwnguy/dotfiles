#!/bin/bash

LOG_FILE="$HOME/.local/share/spotify-notify.log"
PREV_TRACK=""

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

if [[ -f "$LOG_FILE" ]] && [[ $(stat -c%s "$LOG_FILE" 2>/dev/null) -gt 1048576 ]]; then
    mv "$LOG_FILE" "${LOG_FILE}.old"
fi

log "========================================="
log "Spotify notification daemon started"
log "PID: $$"
log "========================================="

log "Waiting for Spotify MPRIS interface..."
while ! playerctl -p spotify status &>/dev/null; do
    sleep 5
done
log "Spotify detected! Status: $(playerctl -p spotify status)"

playerctl -p spotify -F metadata --format $'{{artist}}\t{{title}}\t{{mpris:artUrl}}' 2>/dev/null | while IFS=$'\t' read -r artist title art_url; do
    
    log "RAW: artist='$artist' title='$title' art='$art_url'"
    
    CURRENT="${artist} - ${title}"
    
    if [[ "$CURRENT" != "$PREV_TRACK" && -n "$title" ]]; then
        if [[ -n "$art_url" ]]; then
            log "Downloading album art..."
            if curl -s "$art_url" -o /tmp/spotify_album_art.png 2>/dev/null; then
                log "Album art downloaded successfully"
            else
                log "WARNING: Album art download failed"
            fi
            
            log "Sending notification..."
            notify-send -a "Spotify" \
                -i /tmp/spotify_album_art.png \
                -h string:x-dunst-stack-tag:spotify \
                -- "$title" "$artist"
        else
            log "No album art, using default icon"
            notify-send -a "Spotify" \
                -i spotify \
                -h string:x-dunst-stack-tag:spotify \
                -- "$title" "$artist"
        fi
        
        log "✅ Notification sent: $title — $artist"
        PREV_TRACK="$CURRENT"
    else
        log "SKIPPED: Same track or empty title"
    fi
    
    log "-----------------------------------------"
done

log "playerctl exited — Spotify probably closed"
EOF

chmod +x ~/.config/scripts/spotify-notify.sh
