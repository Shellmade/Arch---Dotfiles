#!/bin/bash
# Screensaver script — runs tte in a loop, dismisses on keypress, focus loss, or SIGTERM.

screensaver_in_focus() {
  hyprctl activewindow -j | jq -e '.title == "hypr-screensaver"' >/dev/null 2>&1
}

exit_screensaver() {
  hyprctl keyword cursor:invisible false &>/dev/null || true
  [[ -n "$TTE_PID" ]] && kill "$TTE_PID" 2>/dev/null
  exit 0
}

trap exit_screensaver SIGINT SIGTERM SIGHUP SIGQUIT

printf '\033]11;rgb:00/00/00\007'   # black background
hyprctl keyword cursor:invisible true &>/dev/null

# Grace period: give Hyprland time to focus and fullscreen the window
# before the dismissal checks start (avoids false-positive on open).
sleep 2

while true; do
  /usr/sbin/tte \
    --input-file ~/.local/scripts/screensaver.txt \
    --frame-rate 120 \
    --canvas-width 0 \
    --canvas-height 0 \
    --reuse-canvas \
    --anchor-canvas c \
    --anchor-text c \
    --random-effect \
    --exclude-effects dev_worm \
    --no-eol \
    --no-restore-cursor &
  TTE_PID=$!

  # Poll while tte is alive: exit on keypress OR focus loss
  while kill -0 "$TTE_PID" 2>/dev/null; do
    if read -n1 -t 1 -r || ! screensaver_in_focus; then
      exit_screensaver
    fi
  done
  # tte finished its animation cycle naturally — loop restarts it
done
