#!/bin/bash

# Rofi Power Menu Script

# Options
shutdown=" Shutdown"
reboot=" Reboot"
lock=" Lock"
logout=" Logout"
cancel=" Cancel"

# Rofi command
rofi_cmd() {
    rofi -dmenu \
        -p "" \
        -theme ~/.local/share/rofi/themes/nord-powermenu.rasi \
        -lines 5
}

# Display options and get selection
chosen="$(echo -e "$lock\n$logout\n$reboot\n$shutdown\n$cancel" | rofi_cmd)"

# Execute action based on selection
case $chosen in
    $shutdown)
        systemctl poweroff
        ;;
    $reboot)
        systemctl reboot
        ;;
    $lock)
        # Change this to your lock command (i3lock, betterlockscreen, etc.)
        hyprlock
        ;;
    $logout)
        # Change this based on your window manager/desktop environment
        # For i3: i3-msg exit
        # For bspwm: bspc quit
        # For KDE: qdbus org.kde.ksmserver /KSMServer logout 0 0 0
        # For GNOME: gnome-session-quit --logout --no-prompt
        hyprctl dispatch exit
        ;;
    $cancel)
        exit 0
        ;;
esac
