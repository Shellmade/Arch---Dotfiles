#!/bin/bash
# Mako Notification History Viewer with Rofi

# Get notification history from mako
history=$(makoctl history)

# Check if there's any history
if [ -z "$history" ]; then
    notify-send "Notification History" "No notifications in history"
    exit 0
fi

# Parse the plain text output and format it
# Extract notification titles (lines starting with "Notification")
formatted=$(echo "$history" | grep "^Notification" | sed 's/Notification [0-9]*: //')

# If no notifications found
if [ -z "$formatted" ]; then
    notify-send "Notification History" "No notifications in history"
    exit 0
fi

# Display in rofi
echo "$formatted" | rofi -dmenu -p "Notification History" -theme nord-squared -i
