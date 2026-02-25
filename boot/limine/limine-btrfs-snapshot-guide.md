# Limine Bootloader: BTRFS Snapshots & Multi-Boot Setup Guide

A comprehensive guide for setting up automatic BTRFS snapshots with Limine bootloader integration and multi-boot OS detection on Arch Linux.

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Dependencies](#dependencies)
4. [Part 1: Automatic Snapshots on Package Installation](#part-1-automatic-snapshots-on-package-installation)
5. [Part 2: Limine Snapshot Integration](#part-2-limine-snapshot-integration)
6. [Part 3: Detecting Other Operating Systems](#part-3-detecting-other-operating-systems)
7. [Configuration Reference](#configuration-reference)
8. [Troubleshooting](#troubleshooting)

---

## Overview

This guide sets up three key features:

1. **Automatic BTRFS Snapshots** - Creates pre/post snapshots every time you install, upgrade, or remove packages with pacman
2. **Limine Boot Menu Integration** - Automatically adds bootable snapshot entries to your Limine bootloader
3. **Multi-Boot OS Detection** - Detects and adds entries for other operating systems (Windows, other Linux distros)

This setup is similar to what CachyOS and other distributions provide out of the box.

---

## Prerequisites

Before starting, ensure you have:

- **Arch Linux** (or Arch-based distro)
- **BTRFS filesystem** with a proper subvolume layout
- **Limine bootloader** installed and configured
- **yay** or another AUR helper (for AUR packages)

### Required BTRFS Subvolume Layout

Your BTRFS should have a layout similar to:

```
/ (root)           → subvol=/@
/.snapshots        → subvol=/@/.snapshots (or separate subvolume)
/home              → subvol=/@home (optional, for home snapshots)
```

Verify your layout:

```bash
sudo btrfs subvolume list /
```

---

## Dependencies

### Official Repository Packages

| Package | Description |
|---------|-------------|
| `snapper` | Manages BTRFS/LVM snapshots |
| `snap-pac` | Pacman hooks for automatic pre/post snapshots |
| `os-prober` | Detects other operating systems |

### AUR Packages

| Package | Description |
|---------|-------------|
| `limine-snapper-sync` | Syncs snapper snapshots to Limine boot menu |
| `limine-mkinitcpio-hook` | Updates Limine entries when kernels change |

---

## Part 1: Automatic Snapshots on Package Installation

### Step 1: Install Snapper

```bash
sudo pacman -S snapper
```

### Step 2: Create Snapper Configuration for Root

If `/.snapshots` doesn't exist as a subvolume, create it first:

```bash
# Only if /.snapshots doesn't exist
sudo btrfs subvolume create /.snapshots
```

Create the snapper configuration:

```bash
sudo snapper -c root create-config /
```

### Step 3: Configure Snapper

Edit `/etc/snapper/configs/root`:

```bash
sudo nano /etc/snapper/configs/root
```

Recommended settings:

```ini
# Allow specific users to use snapper (add your username)
ALLOW_USERS="yourusername"

# Enable timeline snapshots (hourly automatic snapshots)
TIMELINE_CREATE="yes"
TIMELINE_CLEANUP="yes"

# Limits for timeline snapshots
TIMELINE_MIN_AGE="1800"
TIMELINE_LIMIT_HOURLY="5"
TIMELINE_LIMIT_DAILY="7"
TIMELINE_LIMIT_WEEKLY="0"
TIMELINE_LIMIT_MONTHLY="0"
TIMELINE_LIMIT_YEARLY="0"

# Limits for numbered snapshots (from snap-pac)
NUMBER_CLEANUP="yes"
NUMBER_MIN_AGE="1800"
NUMBER_LIMIT="50"
NUMBER_LIMIT_IMPORTANT="10"
```

### Step 4: Install snap-pac

```bash
sudo pacman -S snap-pac
```

This installs pacman hooks that automatically create:
- **Pre-snapshot**: Before any package transaction
- **Post-snapshot**: After any package transaction

### Step 5: Enable Snapper Services

```bash
# Enable automatic cleanup of old snapshots
sudo systemctl enable --now snapper-cleanup.timer

# Optional: Enable timeline snapshots (hourly)
sudo systemctl enable --now snapper-timeline.timer
```

### Step 6: Verify Setup

Install a test package and check snapshots:

```bash
sudo pacman -S htop
sudo snapper -c root list
```

You should see pre/post snapshot pairs.

---

## Part 2: Limine Snapshot Integration

This makes your snapshots bootable from the Limine menu.

### Step 1: Install AUR Packages

Using yay (or your preferred AUR helper):

```bash
yay -S limine-snapper-sync limine-mkinitcpio-hook
```

The `limine-mkinitcpio-hook` will automatically update your `/boot/limine.conf` during installation.

### Step 2: Enable the Sync Service

```bash
sudo systemctl enable --now limine-snapper-sync.service
```

### Step 3: Configure limine-snapper-sync

Create/edit `/etc/default/limine`:

```bash
sudo nano /etc/default/limine
```

Add configuration:

```ini
# Target OS name displayed in boot menu
TARGET_OS_NAME="Arch Linux"

# Maximum number of snapshots shown in boot menu
MAX_SNAPSHOT_ENTRIES=8

# Snapper configuration to use
SNAPPER_CONFIG_NAME="root"

# BTRFS subvolume paths
ROOT_SUBVOLUME_PATH="/@"
ROOT_SNAPSHOTS_PATH="/@/.snapshots"

# Restore method: 'replace' or 'overlay'
# replace: boots directly into snapshot (read-only until rollback)
# overlay: boots with overlay filesystem (changes don't persist)
RESTORE_METHOD=replace

# Hash function for file integrity
HASH_FUNCTION=xxhash
```

### Step 4: Verify Integration

Check that snapshots appear in Limine:

```bash
sudo limine-snapper-list
```

You should see your recent snapshots listed.

### How It Works

1. **snap-pac** creates snapshots on every pacman transaction
2. **limine-snapper-sync** monitors for new snapshots
3. When a new snapshot is created, it automatically:
   - Copies kernel and initramfs to a history directory
   - Adds a boot entry to `/boot/limine.conf`
   - Configures the entry to boot into the snapshot's subvolume

---

## Part 3: Detecting Other Operating Systems

### Step 1: Install os-prober

```bash
sudo pacman -S os-prober
```

### Step 2: Run os-prober

```bash
sudo os-prober
```

Example output for Windows:
```
/dev/nvme0n1p1@/EFI/Microsoft/Boot/bootmgfw.efi:Windows Boot Manager:Windows:efi
```

### Step 3: Get Partition UUID

For each detected OS, get the EFI partition's PARTUUID:

```bash
# Replace /dev/nvme0n1p1 with your Windows EFI partition
blkid /dev/nvme0n1p1 | grep -oP 'PARTUUID="\K[^"]+'
```

### Step 4: Add Entry to limine.conf

Edit `/boot/limine.conf`:

```bash
sudo nano /boot/limine.conf
```

Add at the end of the file:

```ini
/+Other Operating Systems
//Windows Boot Manager
    protocol: efi
    image_path: guid(YOUR-PARTUUID-HERE):/EFI/Microsoft/Boot/bootmgfw.efi
```

Replace `YOUR-PARTUUID-HERE` with the PARTUUID from Step 3.

### For BIOS Systems (Legacy Boot)

If you're chainloading a BIOS system:

```ini
//Other Linux
    protocol: bios
    drive: 1
    partition: 1
```

### Automating OS Detection (Optional Script)

Create `/usr/local/bin/limine-os-detect`:

```bash
#!/bin/bash
# Detect and add other OS entries to limine.conf

LIMINE_CONF="/boot/limine.conf"

# Remove existing "Other Operating Systems" section
sudo sed -i '/^\/+Other Operating Systems/,/^\/[^\/]/{ /^\/[^\/]/!d }' "$LIMINE_CONF"
sudo sed -i '/^\/+Other Operating Systems/d' "$LIMINE_CONF"

# Run os-prober
OS_LIST=$(sudo os-prober 2>/dev/null)

if [ -z "$OS_LIST" ]; then
    echo "No other operating systems detected."
    exit 0
fi

echo "" | sudo tee -a "$LIMINE_CONF"
echo "/+Other Operating Systems" | sudo tee -a "$LIMINE_CONF"

while IFS=: read -r device name type boot_type; do
    if [ "$boot_type" = "efi" ]; then
        # Extract device and path
        DEV=$(echo "$device" | cut -d'@' -f1)
        EFI_PATH=$(echo "$device" | cut -d'@' -f2)
        
        # Get PARTUUID
        PARTUUID=$(blkid "$DEV" -s PARTUUID -o value)
        
        if [ -n "$PARTUUID" ]; then
            echo "//$name" | sudo tee -a "$LIMINE_CONF"
            echo "    protocol: efi" | sudo tee -a "$LIMINE_CONF"
            echo "    image_path: guid($PARTUUID):$EFI_PATH" | sudo tee -a "$LIMINE_CONF"
        fi
    fi
done <<< "$OS_LIST"

echo "OS detection complete. Added entries to $LIMINE_CONF"
```

Make it executable:

```bash
sudo chmod +x /usr/local/bin/limine-os-detect
```

Run whenever you want to refresh OS detection:

```bash
sudo limine-os-detect
```

---

## Configuration Reference

### Key Files

| File | Purpose |
|------|---------|
| `/boot/limine.conf` | Main Limine bootloader configuration |
| `/etc/default/limine` | limine-snapper-sync configuration |
| `/etc/snapper/configs/root` | Snapper configuration for root |
| `/etc/snap-pac.ini` | snap-pac configuration (optional) |

### Limine Entry Syntax

```ini
# Directory (submenu) - note the +
/+Menu Name

# Entry inside directory - double slash
//Entry Name
    protocol: linux|efi|bios
    path: boot():/path/to/kernel
    cmdline: kernel parameters
    module_path: boot():/path/to/initramfs

# Nested entry - triple slash
///Sub-Entry Name
```

### Useful Commands

```bash
# List all snapper snapshots
sudo snapper -c root list

# List snapshots in Limine
sudo limine-snapper-list

# Show limine-snapper-sync info
sudo limine-snapper-info

# Manually sync snapshots to Limine
sudo limine-snapper-sync

# Detect other operating systems
sudo os-prober

# Check service status
systemctl status limine-snapper-sync.service
systemctl status snapper-cleanup.timer
```

---

## Troubleshooting

### Snapshots Not Appearing in Boot Menu

1. Check if the service is running:
   ```bash
   systemctl status limine-snapper-sync.service
   ```

2. Manually trigger a sync:
   ```bash
   sudo limine-snapper-sync
   ```

3. Verify snapper configuration name matches:
   ```bash
   grep SNAPPER_CONFIG_NAME /etc/default/limine
   snapper list-configs
   ```

### "No permissions" Error with Snapper

Add your user to the snapper config:

```bash
sudo snapper -c root set-config "ALLOW_USERS=yourusername"
```

Or always use `sudo` with snapper commands.

### os-prober Not Detecting Windows

1. Ensure the Windows EFI partition is accessible:
   ```bash
   sudo mkdir -p /mnt/win_efi
   sudo mount /dev/nvme0n1p1 /mnt/win_efi  # Adjust device
   ls /mnt/win_efi/EFI/
   ```

2. Re-run os-prober with partition mounted:
   ```bash
   sudo os-prober
   ```

3. Unmount after detection:
   ```bash
   sudo umount /mnt/win_efi
   ```

### Boot Entry Not Working

1. Verify the PARTUUID is correct:
   ```bash
   blkid | grep -i efi
   ```

2. Check the EFI path exists:
   ```bash
   sudo mount /dev/nvme0n1p1 /mnt
   ls /mnt/EFI/Microsoft/Boot/bootmgfw.efi
   sudo umount /mnt
   ```

### Snapshot Boot Shows Read-Only Filesystem

This is expected with `RESTORE_METHOD=replace`. The snapshot is read-only until you perform a rollback:

```bash
# To rollback to a snapshot
sudo snapper -c root rollback <snapshot_number>
```

---

## Summary

After following this guide, you will have:

✅ **Automatic pre/post snapshots** on every package operation  
✅ **Bootable snapshots** in your Limine boot menu  
✅ **Automatic cleanup** of old snapshots  
✅ **Windows/other OS** entries in boot menu  
✅ **Easy rollback** capability if an update breaks your system  

This setup provides a safety net similar to what CachyOS and other modern distributions offer, letting you easily recover from problematic updates by booting into a previous snapshot.

---

## Credits

- [Limine Bootloader](https://github.com/limine-bootloader/limine)
- [limine-snapper-sync (AUR)](https://aur.archlinux.org/packages/limine-snapper-sync)
- [Snapper](http://snapper.io/)
- [snap-pac](https://github.com/wesbarnett/snap-pac)
- [CachyOS](https://cachyos.org/) - For inspiration on the setup
