#!/bin/bash
# @fileOverview Akizzz-Panel Uninstallation Script
# @author Akila Widuruwan
# @Copyright © 2025 Akizzz-Panel
# @license MIT
#
# Uninstallation script for Akizzz-Panel
# Repository: https://github.com/Akila-Widuruwan/Akizzz-Panel

echo "========================================"
echo "   Akizzz-Panel Uninstaller"
echo "========================================"
echo ""
echo "This script will uninstall Akizzz-Panel and all associated files."
echo "Are you sure you want to proceed? (y/n)"
read CONFIRM

if [ "$CONFIRM" != "y" ]; then
    echo "Uninstallation canceled."
    exit 0
fi

# Stop and disable the systemd service
echo ""
echo "Stopping and disabling the Akizzz-Panel service..."
sudo systemctl stop akizzz-panel 2>/dev/null || echo "Service not running"
sudo systemctl disable akizzz-panel 2>/dev/null || echo "Service not enabled"

# Remove the systemd service file
echo "Removing the Akizzz-Panel systemd service file..."
sudo rm -f /etc/systemd/system/akizzz-panel.service

# Reload systemd to reflect changes
sudo systemctl daemon-reload

# Ask for the OS username used during installation
echo ""
echo "Enter the OS username used during installation (e.g., ubuntu, root):"
read USERNAME

# Validate username
if [ -z "$USERNAME" ]; then
    echo "No username provided. Exiting."
    exit 1
fi

# Determine home directory
if [ "$USERNAME" == "root" ]; then
    HOME_DIR="/root"
else
    HOME_DIR="/home/$USERNAME"
fi

# Remove the Akizzz-Panel directory and its contents
echo ""
echo "Removing the Akizzz-Panel directory..."
if [ -d "$HOME_DIR/Akizzz-Panel" ]; then
    sudo rm -rf "$HOME_DIR/Akizzz-Panel"
    echo "✅ Removed $HOME_DIR/Akizzz-Panel"
else
    echo "⚠️  Directory $HOME_DIR/Akizzz-Panel not found"
fi

# Remove SSL certificates
echo ""
echo "Removing SSL certificates..."
if [ -d "/var/lib/Akizzz-Panel" ]; then
    sudo rm -rf /var/lib/Akizzz-Panel
    echo "✅ Removed /var/lib/Akizzz-Panel"
else
    echo "⚠️  SSL certificates directory not found"
fi

# Remove acme.sh (optional)
echo ""
echo "Do you want to remove acme.sh (SSL certificate tool)? (y/n)"
echo "(Note: Only remove if it was installed specifically for Akizzz-Panel)"
read REMOVE_ACME

if [ "$REMOVE_ACME" == "y" ]; then
    echo "Removing acme.sh..."
    
    # Try to remove from user's home
    if [ -d "$HOME_DIR/.acme.sh" ]; then
        rm -rf "$HOME_DIR/.acme.sh"
        echo "✅ Removed $HOME_DIR/.acme.sh"
    fi
    
    # Try to remove from root
    if [ -d "/root/.acme.sh" ]; then
        sudo rm -rf /root/.acme.sh
        echo "✅ Removed /root/.acme.sh"
    fi
    
    # Remove cron job added by acme.sh
    echo "Removing acme.sh cron job..."
    crontab -l 2>/dev/null | grep -v "acme.sh --cron" | crontab - 2>/dev/null || true
    sudo crontab -l 2>/dev/null | grep -v "acme.sh --cron" | sudo crontab - 2>/dev/null || true
else
    echo "Skipping acme.sh removal."
fi

# Remove log files
echo ""
echo "Removing Akizzz-Panel log files..."
if [ -f "/var/log/akizzz-panel.log" ]; then
    sudo rm -f /var/log/akizzz-panel.log
    echo "✅ Removed /var/log/akizzz-panel.log"
else
    echo "⚠️  Log file not found"
fi

# Optional: Remove Python dependencies
echo ""
echo "Do you want to uninstall Python dependencies installed for Akizzz-Panel? (y/n)"
echo "(Note: Only remove if these packages are not used by other applications)"
read REMOVE_DEPS

if [ "$REMOVE_DEPS" == "y" ]; then
    echo "Uninstalling Python dependencies..."
    sudo apt remove -y python3-pip python3-venv git sqlite3 socat 2>/dev/null || echo "Some packages were not installed"
    sudo apt autoremove -y
    echo "✅ Python dependencies removed"
else
    echo "Skipping Python dependency removal."
fi

# Optional: Remove database permissions (restore defaults)
echo ""
echo "Do you want to restore default permissions for /etc/x-ui/x-ui.db? (y/n)"
read RESTORE_DB

if [ "$RESTORE_DB" == "y" ] && [ -f "/etc/x-ui/x-ui.db" ]; then
    sudo chown root:root /etc/x-ui/x-ui.db
    sudo chmod 600 /etc/x-ui/x-ui.db
    echo "✅ Database permissions restored to default"
fi

# Final message
echo ""
echo "========================================"
echo "   Uninstallation Complete! ✅"
echo "========================================"
echo "Akizzz-Panel has been successfully uninstalled."
echo ""
echo "Thank you for using Akizzz-Panel!"
echo "========================================"