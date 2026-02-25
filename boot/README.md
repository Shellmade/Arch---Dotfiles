# Boot & System Configuration

This folder contains bootloader and login manager configurations that require root access to modify on a live system.

## Contents

### limine/
- **limine-btrfs-snapshot-guide.md** - Complete setup guide for:
  - Automatic BTRFS snapshots with Limine integration
  - Multi-boot OS detection
  - snapper/snap-pac configuration
  - limine-snapper-sync and limine-mkinitcpio-hook setup

### ly/
- Login manager configuration (display manager)
- Theme and behavior settings
- Config path: `/etc/ly/`

### snapper/
- BTRFS snapshot management configuration
- Automatic pre/post install snapshots
- Snapshot retention policies

## Files to Copy Manually (require root)

These files are in `/etc/` and require root/sudo to access and copy:

```bash
# Limine configurations
/etc/limine-entry-tool.conf
/etc/limine-entry-tool.d/
/etc/limine-snapper-sync.conf

# Ly login manager
/etc/ly/config.ini (or similar)

# Snapper
/etc/snapper/configs/
/etc/snapper/snapper.conf
```

### Manual Copy Command

```bash
# Copy as root
sudo cp /etc/limine-entry-tool.conf ~/Documents/dotfiles/boot/limine/
sudo cp -r /etc/limine-entry-tool.d/ ~/Documents/dotfiles/boot/limine/
sudo cp /etc/limine-snapper-sync.conf ~/Documents/dotfiles/boot/limine/
sudo cp -r /etc/ly/ ~/Documents/dotfiles/boot/
sudo cp -r /etc/snapper/configs/ ~/Documents/dotfiles/boot/snapper/

# Then restore ownership
sudo chown -R $USER:$USER ~/Documents/dotfiles/boot/
```

## Installation on New System

### Limine Snapshot Setup

1. Follow the guide in `limine-btrfs-snapshot-guide.md`
2. Install required AUR packages:
   ```bash
   yay -S limine-snapper-sync limine-mkinitcpio-hook snap-pac
   ```
3. Copy config files from this folder to `/etc/` with sudo

### Ly Login Manager

1. Install Ly: `yay -S ly`
2. Copy ly config: `sudo cp -r ly/* /etc/ly/`
3. Enable service: `sudo systemctl enable ly.service`

### Snapper

1. Install: `pacman -S snapper snap-pac`
2. Copy configs: `sudo cp -r snapper/* /etc/snapper/`
3. Initialize: `sudo snapper create-config /`

## Important Notes

- These configs require elevated privileges to view/edit on the running system
- The guide is self-contained and can be followed independently
- Snapshot integration requires BTRFS filesystem
- Ly is optional - only needed if using it as login manager
- GRUB users should ignore Limine sections; adapt as needed
