import subprocess
import re
import os
import sys
import argparse
import time # Added time for sleep
import json

# Function to send notifications
def notify(title, message):
    subprocess.run(["notify-send", title, message])

# Keep the existing update_hyprpaper_config function
def update_hyprpaper_config(config_path, wallpaper_path):
    """
    Updates the Hyprpaper configuration file to set the default wallpaper.
    If the file doesn't exist, it creates it.
    """
    try:
        lines = []
        if os.path.exists(config_path):
            with open(config_path, 'r') as f:
                lines = f.readlines()

        new_lines = []
        preload_found = False
        wallpaper_found = False

        for line in lines:
            if line.strip().startswith("preload = "):
                new_lines.append(f"preload = {wallpaper_path}\n")
                preload_found = True
            elif line.strip().startswith("wallpaper = HDMI-A-2,"):
                new_lines.append(f"wallpaper = HDMI-A-2,{wallpaper_path}\n")
                wallpaper_found = True
            else:
                new_lines.append(line)

        if not preload_found:
            new_lines.insert(0, f"preload = {wallpaper_path}\n")
        if not wallpaper_found:
            new_selection = f"wallpaper = HDMI-A-2,{wallpaper_path}\n"
            if not preload_found: # If preload was just added, insert wallpaper after it
                new_lines.insert(1, new_selection)
            else:
                new_lines.append(new_selection)

        os.makedirs(os.path.dirname(config_path), exist_ok=True) # Ensure directory exists
        with open(config_path, 'w') as f:
            f.writelines(new_lines)
        notify("Theming Tool", f"Successfully updated Hyprpaper config: {os.path.basename(config_path)}")
    except Exception as e:
        notify("Theming Tool Error", f"Failed to update Hyprpaper config {os.path.basename(config_path)}: {e}")
        print(f"Error updating Hyprpaper config {config_path}: {e}") # Print to stderr for debugging


def update_hyprlock_background(wallpaper_path):
    """Updates the wallpaper background path in hyprlock.conf after matugen has written it."""
    hyprlock_conf = os.path.expanduser("~/.config/hypr/hyprlock.conf")
    try:
        with open(hyprlock_conf, 'r') as f:
            text = f.read()
        text = re.sub(r'path\s*=\s*.*', f'path = {wallpaper_path}', text)
        with open(hyprlock_conf, 'w') as f:
            f.write(text)
        notify("Theming Tool", "Hyprlock background path updated.")
    except Exception as e:
        notify("Theming Tool Error", f"Failed to update hyprlock background: {e}")
        print(f"Error updating hyprlock background: {e}")


def apply_matugen_theme(wallpaper_path):
    if not os.path.exists(wallpaper_path):
        notify("Theming Tool Error", f"Wallpaper file not found: {wallpaper_path}")
        sys.exit(1)

    notify("Theming Tool", f"Applying theme from: {os.path.basename(wallpaper_path)}")

    try:
        # Run matugen to generate colors and apply templates defined in config.toml
        command = ["matugen", "--config", os.path.expanduser("~/.config/matugen/config.toml"), "--type", "scheme-vibrant", "--contrast", "0.5", "image", wallpaper_path]
        
        result = subprocess.run(command, capture_output=True, text=True, check=True)
        
        # print("Matugen stdout:", result.stdout) # For debugging
        # if result.stderr:
        #     print("Matugen stderr:", result.stderr) # For debugging

        if result.returncode != 0:
            notify("Theming Tool Error", f"Matugen failed: {result.stderr.strip()}")
            sys.exit(1)

        notify("Theming Tool", "Matugen theme generated and applied to config files.")

        # Update hyprlock background path to the new wallpaper
        update_hyprlock_background(wallpaper_path)

        # Update hyprpaper.conf for persistence (existing logic, simplified)
        hyprpaper_config_path = os.path.expanduser("~/.config/hypr/hyprpaper.conf")
        update_hyprpaper_config(hyprpaper_config_path, wallpaper_path)

        # Set the wallpaper for the current session via hyprpaper IPC.
        # The config update above already handles persistence across reboots.
        # Killing and restarting hyprpaper causes a race condition where it
        # enumerates monitors before parsing the config (shows 'no target').
        # The IPC wallpaper command auto-preloads and works on the running instance.
        monitors_result = subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True)
        monitors = json.loads(monitors_result.stdout)
        for m in monitors:
            subprocess.run(["hyprctl", "hyprpaper", "wallpaper", f"{m['name']},{wallpaper_path}"], check=False)
        notify("Theming Tool", "Wallpaper applied for current session.")

        # Reload Hyprland for changes to take effect
        subprocess.run(["hyprctl", "reload"], check=True)
        notify("Theming Tool", "Hyprland reloaded.")

        # Kill all running Rofi instances to force them to reload their theme on next launch
        subprocess.run(["killall", "rofi"], check=False) # check=False to prevent error if no rofi is running
        notify("Theming Tool", "Rofi instances killed to reload themes.")

        # Restart Waybar and Mako (from user's original script)
        subprocess.run(["killall", "waybar"], check=False)
        time.sleep(0.5)
        subprocess.Popen(["waybar"])
        notify("Theming Tool", "Waybar restarted.")

        subprocess.run(["killall", "mako"], check=False)
        time.sleep(0.5)
        subprocess.Popen(["mako"])
        notify("Theming Tool", "Mako restarted.")

        subprocess.run(["killall", "swayosd-server"], check=False)
        time.sleep(0.5)
        subprocess.Popen(["swayosd-server", "--style", os.path.expanduser("~/.config/swayosd/style.css")])

        notify("Theming Tool", "Theme application complete!")

    except FileNotFoundError as e:
        notify("Theming Tool Error", f"Command not found: {e.filename}. Ensure it's installed and in PATH.")
        sys.exit(1)
    except subprocess.CalledProcessError as e:
        notify("Theming Tool Error", f"Command failed: {e.cmd}. Stderr: {e.stderr.strip()}")
        sys.exit(1)
    except Exception as e:
        notify("Theming Tool Error", f"An unexpected error occurred: {e}")
        sys.exit(1)


if __name__ == "__main__":
    try:
        parser = argparse.ArgumentParser(description="Apply a matugen theme based on a wallpaper and set it in Hyprland.")
        parser.add_argument("wallpaper_path", help="Path to the wallpaper image.")
        args = parser.parse_args()

        wallpaper_path_expanded = os.path.expanduser(args.wallpaper_path)
        apply_matugen_theme(wallpaper_path_expanded)
    except Exception as e:
        print(f"An unhandled error occurred in theming_tool.py: {e}", file=sys.stderr)
        sys.exit(1)