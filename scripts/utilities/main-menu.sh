#!/bin/bash

# Rofi Main Menu Script

ROFI_THEME_DRUN=~/.local/share/rofi/themes/nord-squared.rasi   # For app launcher (drun mode)
ROFI_THEME_MENU=~/.local/share/rofi/themes/nord-powermenu.rasi # For all navigation menus

# Function to get current wallpaper from hyprpaper (still useful for initial load)
get_current_wallpaper() {
    hyprctl hyprpaper active | grep "wallpaper" | awk '{print $NF}' | tr -d '\n'
}

# --- Main Menu Options ---
option_system="  System"
option_settings="  Settings"
option_applications="  Applications"
option_theming="  Theming"
option_cancel="  Cancel"

main_menu_selection="$(echo -e "$option_system\n$option_settings\n$option_applications\n$option_theming\n$option_cancel" | rofi -dmenu -p "" -no-custom -theme "$ROFI_THEME_MENU" -lines 5)"

case $main_menu_selection in
    "$option_system")
        # --- System Sub-Menu Options ---
        system_lock="  Lock"
        system_logout="  Logout"
        system_reboot="  Reboot"
        system_shutdown="  Shutdown"
        system_suspend="  Suspend"
        system_back="  Back"

        system_selection="$(echo -e "$system_lock\n$system_logout\n$system_reboot\n$system_shutdown\n$system_suspend\n$system_back" | rofi -dmenu -p "" -no-custom -theme "$ROFI_THEME_MENU" -lines 6)"

        case $system_selection in
            "$system_lock")
                hyprlock
                ;;
            "$system_logout")
                hyprctl dispatch exit
                ;;
            "$system_reboot")
                systemctl reboot
                ;;
            "$system_shutdown")
                systemctl poweroff
                ;;
            "$system_suspend")
                systemctl suspend
                ;;
            "$system_back")
                exec "$0" # Go back to main menu
                ;;
        esac
        ;;

    "$option_settings")
        # --- Settings Sub-Menu Options ---
        settings_hyprland_conf="  Hyprland Config"
        settings_rofi_conf="  Rofi Config" # This will still be nord-squared for editing
        settings_mako_conf="  Mako Config"
        settings_waybar_conf="  Waybar Config"
        settings_hyprlock_conf="  Hyprlock Config"
        settings_theming_tool="  Run Theming Tool"
        settings_back="  Back"

        settings_selection="$(echo -e "$settings_hyprland_conf\n$settings_rofi_conf\n$settings_mako_conf\n$settings_waybar_conf\n$settings_hyprlock_conf\n$settings_theming_tool\n$settings_back" | rofi -dmenu -p "" -no-custom -theme "$ROFI_THEME_MENU" -lines 7)"

        case $settings_selection in
            "$settings_hyprland_conf")
                # $EDITOR might not be set in this context. Use a default if not.
                ${EDITOR:-nvim} ~/.config/hypr/hyprland.conf
                ;;
            "$settings_rofi_conf")
                # When editing the Rofi config, still use the nord-squared for the text editor
                ${EDITOR:-nvim} ~/.local/share/rofi/themes/nord-squared.rasi
                ;;
            "$settings_mako_conf")
                ${EDITOR:-nvim} ~/.config/mako/config
                ;;
            "$settings_waybar_conf")
                ${EDITOR:-nvim} ~/.config/waybar/style.css
                ;;
            "$settings_hyprlock_conf")
                ${EDITOR:-nvim} ~/.config/hypr/hyprlock.conf
                ;;
            "$settings_theming_tool")
                # Open Rofi filebrowser to choose wallpaper for theming
                chosen_wallpaper=$(ls -1 /home/cgp/Pictures/Wallpapers/ | rofi -dmenu -theme "$ROFI_THEME_DRUN")
                if [ -n "$chosen_wallpaper" ]; then
                    chosen_wallpaper="/home/cgp/Pictures/Wallpapers/$chosen_wallpaper"
                    notify-send "Theming Tool" "Applying theme from: $(basename "$chosen_wallpaper")"
                                    python3 ~/.local/scripts/theming_tool.py "$chosen_wallpaper"
                                    if [ $? -eq 0 ]; then # Check exit code of python script
                                        notify-send "Theming Tool" "Theme applied successfully!"
                                        exec "$0" # Re-execute main-menu.sh to apply new theme
                                    else
                                        notify-send "Theming Tool Error" "Failed to apply theme. Check logs."
                                    fi                else
                    notify-send "Theming Tool" "No wallpaper selected."
                fi
                ;;
            "$settings_back")
                exec "$0" # Go back to main menu
                ;;
        esac
        ;;

    "$option_applications")
        # --- Applications Sub-Menu Options ---
        app_terminal="  Terminal"
        app_file_manager="  File Manager"
        app_launcher="  App Launcher"
        app_back="  Back"

        app_selection="$(echo -e "$app_terminal\n$app_file_manager\n$app_launcher\n$app_back" | rofi -dmenu -p "" -no-custom -theme "$ROFI_THEME_MENU" -lines 4)"

        case $app_selection in
            "$app_terminal")
                ghostty # User's default terminal from hyprland.conf
                ;;
            "$app_file_manager")
                dolphin # User's default file manager from hyprland.conf
                ;;
            "$app_launcher")
                # This should still be the drun mode, which will use the dynamically themed nord-squared.rasi
                rofi -show drun -theme "$ROFI_THEME_DRUN"
                ;;
            "$app_back")
                exec "$0" # Go back to main menu
                ;;
        esac
        ;;

    "$option_theming")
        # Open Rofi filebrowser to choose wallpaper for theming
        chosen_wallpaper=$(ls -1 /home/cgp/Pictures/Wallpapers/ | rofi -dmenu -theme "$ROFI_THEME_DRUN")
        if [ -n "$chosen_wallpaper" ]; then
            chosen_wallpaper="/home/cgp/Pictures/Wallpapers/$chosen_wallpaper"
            notify-send "Theming Tool" "Applying theme from: $(basename "$chosen_wallpaper")"
            python3 ~/.local/scripts/theming_tool.py "$chosen_wallpaper"
            if [ $? -eq 0 ]; then # Check exit code of python script
                notify-send "Theming Tool" "Theme applied successfully!"
                exec "$0" # Re-execute main-menu.sh to apply new theme
            else
                notify-send "Theming Tool Error" "Failed to apply theme. Check logs."
            fi
        else
            notify-send "Theming Tool" "No wallpaper selected."
        fi
        ;;

    "$option_cancel")
        exit 0
        ;;
esac