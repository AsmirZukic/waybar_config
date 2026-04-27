#!/bin/bash
# Network Bandwidth Monitor for Waybar - Fixed Width for Zero Jitter

IFACE=$(ip route | grep default | awk '{print $5}' | head -n 1)
[ -z "$IFACE" ] && IFACE=$(ls /sys/class/net | grep -v lo | head -n 1)

STATE_FILE="/tmp/net_bandwidth_$IFACE"
EXPANDED_FILE="/tmp/waybar-expanded"

CURR_RX=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)
CURR_TX=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0)
CURR_TIME=$(date +%s)

if [ -f "$STATE_FILE" ]; then
    read -r PREV_RX PREV_TX PREV_TIME < "$STATE_FILE"
    [ -z "$PREV_RX" ] && PREV_RX=$CURR_RX
    [ -z "$PREV_TX" ] && PREV_TX=$CURR_TX
    [ -z "$PREV_TIME" ] && PREV_TIME=$CURR_TIME

    INTERVAL=$((CURR_TIME - PREV_TIME))
    [ $INTERVAL -le 0 ] && INTERVAL=1
    
    format_speed() {
        local current=$1
        local previous=$2
        local diff=$(( (current - previous) / INTERVAL ))
        [ $diff -lt 0 ] && diff=0
        
        local speed=""
        if [ $diff -gt 1048576 ]; then
            speed=$(awk "BEGIN {printf \"%.1fM\", $diff/1048576}")
        elif [ $diff -gt 1024 ]; then
            speed=$(awk "BEGIN {printf \"%.0fK\", $diff/1024}")
        else
            speed="${diff}B"
        fi
        # Pad to 5 characters for zero jitter
        printf "%5s" "$speed"
    }
    
    DOWN=$(format_speed $CURR_RX $PREV_RX)
    UP=$(format_speed $CURR_TX $PREV_TX)
else
    DOWN="   0B"; UP="   0B"
fi

echo "$CURR_RX $CURR_TX $CURR_TIME" > "$STATE_FILE"

ICON="󰈀"
[[ "$IFACE" == w* ]] && ICON=""

[ -f "$EXPANDED_FILE" ] && CLASS="expanded" || CLASS="compact"

if [ "$CLASS" == "expanded" ]; then
    TEXT="$ICON ↓$DOWN ↑$UP · $IFACE"
else
    TEXT="$ICON ↓$DOWN ↑$UP"
fi

echo "{\"text\": \"$TEXT\", \"class\": \"$CLASS\", \"tooltip\": \"IFace: $IFACE\"}"
