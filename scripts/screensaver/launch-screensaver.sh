#!/bin/bash
pgrep -f screensaver.sh >/dev/null 2>&1 && exit 0
hyprctl dispatch exec -- ghostty --title=hypr-screensaver -e /home/cgp/.local/scripts/screensaver.sh
