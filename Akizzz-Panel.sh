#!/bin/bash
# @fileOverview Akizzz-Panel Installation Script
# @author Akila Widuruwan
# @Copyright © 2025 Akizzz-Panel
# @license MIT
#
# Installation script for Akizzz-Panel - A Flask-based traffic monitoring panel
# Repository: https://github.com/Akila-Widuruwan/Akizzz-Panel

set -euo pipefail

# -------- UI: Menu --------
show_menu() {
    echo "========================================"
    echo "   Welcome to Akizzz-Panel Installer   "
    echo "========================================"
    echo "Please choose an option:"
    echo "1. Install Akizzz-Panel"
    echo "2. Uninstall Akizzz-Panel"
    echo "3. Exit"
    echo "========================================"
}

while true; do
    show_menu
    read -p "Enter your choice [1-3]: " CHOICE
    case $CHOICE in
        1) echo "Proceeding with Akizzz-Panel installation..."; break ;;
        2)
            echo "Uninstalling Akizzz-Panel..."
            bash <(curl -s https://raw.githubusercontent.com/Akila-Widuruwan/Akizzz-Panel/main/rm-akizzz.sh)
            echo "Akizzz-Panel has been uninstalled."
            exit 0
            ;;
        3) echo "Exiting..."; exit 0 ;;
        *) echo "Invalid choice. Please select a valid option [1-3]." ;;
    esac
done

# -------- Auto-detect username --------
USERNAME="${SUDO_USER:-$(whoami)}"

# If we are truly root (whoami == root), trust whoami instead of SUDO_USER
if [[ "$(whoami)" == "root" ]]; then
  USERNAME="root"
fi

# If still unset or weird, try logname and other fallbacks
if [[ -z "$USERNAME" || "$USERNAME" == "unknown" ]]; then
  POSSIBLE_USER="$(logname 2>/dev/null || true)"
  if [[ -n "${POSSIBLE_USER:-}" && "${POSSIBLE_USER}" != "root" ]]; then
    USERNAME="$POSSIBLE_USER"
  else
    POSSIBLE_USER="$(who -m 2>/dev/null | awk '{print $1}' || true)"
    if [[ -n "$POSSIBLE_USER" ]]; then
      USERNAME="$POSSIBLE_USER"
    fi
  fi
fi

# Resolve home directory
HOME_DIR=$(eval echo "~$USERNAME")

# Validate home directory
if [[ ! -d "$HOME_DIR" ]]; then
  if [[ -d "/root" ]]; then
    USERNAME="root"
    HOME_DIR="/root"
  else
    echo "User '$USERNAME' does not have a valid home directory ($HOME_DIR)."
    exit 1
  fi
fi

# Print detected user
echo -e "✅ Auto-detected system user: \033[1;33m$USERNAME\033[0m"

# -------- Ask for domain & port --------
read -p "Enter your server domain (e.g. your_domain.com): " DOMAIN
read -p "Enter the port (default: 5000): " PORT
PORT=${PORT:-5000}

# -------- Version --------
read -p "Enter the version to install (e.g., v1.0.0) or leave blank for latest: " VERSION
VERSION="${VERSION:-latest}"

# -------- System dependencies --------
echo "Updating packages..."
sudo apt update
echo "Installing required dependencies..."
sudo apt install -y python3-pip python3-venv git sqlite3 socat unzip curl

# -------- Download Akizzz-Panel --------
echo "Downloading Akizzz-Panel version $VERSION..."
if [ "$VERSION" = "latest" ]; then
    DOWNLOAD_URL="https://github.com/Akila-Widuruwan/Akizzz-Panel/archive/refs/heads/main.zip"
else
    DOWNLOAD_URL="https://github.com/Akila-Widuruwan/Akizzz-Panel/archive/refs/tags/$VERSION.zip"
fi

cd "$HOME_DIR"
if curl -L "$DOWNLOAD_URL" -o Akizzz-Panel.zip; then
    echo "Download successful. Extracting files..."
    unzip -o Akizzz-Panel.zip -d "$HOME_DIR"
    EXTRACTED_DIR=$(ls -1 "$HOME_DIR" | grep -E "^Akizzz-Panel-" | head -n 1)
    rm -rf "$HOME_DIR/Akizzz-Panel"
    mv "$HOME_DIR/$EXTRACTED_DIR" "$HOME_DIR/Akizzz-Panel"
    rm Akizzz-Panel.zip
else
    echo "Failed to download Akizzz-Panel version $VERSION. Exiting."
    exit 1
fi

# -------- Verify repo structure --------
if [ ! -d "$HOME_DIR/Akizzz-Panel/templates" ]; then
  echo "Templates directory not found in repo. Exiting."
  exit 1
fi
if [ ! -f "$HOME_DIR/Akizzz-Panel/app.py" ]; then
  echo "ERROR: app.py not found in repo at $HOME_DIR/Akizzz-Panel/app.py"
  echo "Please ensure app.py exists in the repository and re-run this installer."
  exit 1
fi

# -------- Python venv + dependencies --------
echo "Setting up the Python virtual environment..."
cd "$HOME_DIR/Akizzz-Panel"
python3 -m venv venv
source venv/bin/activate
echo "Installing Python dependencies..."
pip install --upgrade pip
if [ -f "requirements.txt" ]; then
  pip install -r requirements.txt
else
  # Pin Flask + Werkzeug to compatible versions
  pip install "flask==2.2.5" "werkzeug==2.2.3" gunicorn psutil requests qrcode[pil]
fi
deactivate

# -------- SSL setup --------
SSL_CONTEXT=""
CERT_DIR="/var/lib/Akizzz-Panel/certs"
sudo mkdir -p "$CERT_DIR"
sudo chown -R "$USERNAME:$USERNAME" "$CERT_DIR"

if [[ -f "$CERT_DIR/$DOMAIN.cer" && -f "$CERT_DIR/$DOMAIN.cer.key" ]]; then
    echo "Valid SSL certificate already exists."
    SSL_CONTEXT="--certfile=$CERT_DIR/$DOMAIN.cer --keyfile=$CERT_DIR/$DOMAIN.cer.key"
else
    echo "Generating SSL certificate..."
    # Install acme.sh (idempotent)
    curl https://get.acme.sh | sh -s email="admin@$DOMAIN" || true

    # Resolve acme.sh path correctly
    ACME="$HOME/.acme.sh/acme.sh"
    if [[ "$HOME" == "/root" && -n "${SUDO_USER:-}" ]]; then
        ACME="/home/$SUDO_USER/.acme.sh/acme.sh"
    fi
    # Fallback to HOME_DIR if needed
    if [[ ! -x "$ACME" && -n "${HOME_DIR:-}" ]]; then
        ACME="$HOME_DIR/.acme.sh/acme.sh"
    fi
    # Final fallback
    if [[ ! -x "$ACME" ]]; then
        ACME="$HOME/.acme.sh/acme.sh"
    fi

    # Use Let's Encrypt
    "$ACME" --set-default-ca --server letsencrypt || true

    # Best-effort: open 80/443
    if command -v ufw >/dev/null 2>&1; then
        sudo ufw allow 80/tcp || true
        sudo ufw allow 443/tcp || true
    fi

    # Best-effort: free up port 80 during issuance
    sudo systemctl stop nginx 2>/dev/null || true
    sudo systemctl stop apache2 2>/dev/null || true

    ISSUE_OK=0
    # Try HTTP-01 (standalone on :80)
    if "$ACME" --issue --force --standalone -d "$DOMAIN" \
        --fullchain-file "$CERT_DIR/$DOMAIN.cer" \
        --key-file "$CERT_DIR/$DOMAIN.cer.key"; then
        ISSUE_OK=1
    else
        echo "HTTP-01 failed, retrying with IPv6 standalone..."
        if "$ACME" --issue --force --standalone --listen-v6 -d "$DOMAIN" \
            --fullchain-file "$CERT_DIR/$DOMAIN.cer" \
            --key-file "$CERT_DIR/$DOMAIN.cer.key"; then
            ISSUE_OK=1
        else
            echo "IPv6 standalone failed, trying ALPN on :443..."
            if "$ACME" --issue --force --alpn -d "$DOMAIN" \
                --fullchain-file "$CERT_DIR/$DOMAIN.cer" \
                --key-file "$CERT_DIR/$DOMAIN.cer.key"; then
                ISSUE_OK=1
            fi
        fi
    fi

    # Fix ownership & set SSL_CONTEXT when we have certs
    if [[ $ISSUE_OK -eq 1 && -f "$CERT_DIR/$DOMAIN.cer" && -f "$CERT_DIR/$DOMAIN.cer.key" ]]; then
        sudo chown "$USERNAME:$USERNAME" "$CERT_DIR/$DOMAIN.cer" "$CERT_DIR/$DOMAIN.cer.key" || true
        echo "SSL certificates generated successfully."
        SSL_CONTEXT="--certfile=$CERT_DIR/$DOMAIN.cer --keyfile=$CERT_DIR/$DOMAIN.cer.key"
    else
        echo "Failed to generate SSL certificates. Continuing without SSL."
        SSL_CONTEXT=""
    fi
fi

# -------- Database permissions --------
echo "Setting permissions for the database file..."
if [ -f "/etc/x-ui/x-ui.db" ]; then
  sudo chmod 644 /etc/x-ui/x-ui.db
  sudo chown "$USERNAME:$USERNAME" /etc/x-ui/x-ui.db
else
  echo "WARNING: /etc/x-ui/x-ui.db not found. The app will still start, but usage queries will fail until the DB exists."
fi

# -------- systemd service --------
SERVICE_FILE="/etc/systemd/system/akizzz-panel.service"

# Stop existing service if running
if systemctl is-active --quiet akizzz-panel; then
    echo "Stopping existing Akizzz-Panel service..."
    sudo systemctl stop akizzz-panel
fi

echo "Setting up systemd service..."
sudo tee "$SERVICE_FILE" >/dev/null <<EOL
[Unit]
Description=Akizzz-Panel Web Application
After=network.target

[Service]
User=$USERNAME
WorkingDirectory=$HOME_DIR/Akizzz-Panel
Environment="DB_PATH=/etc/x-ui/x-ui.db"
ExecStart=/bin/bash -lc 'source $HOME_DIR/Akizzz-Panel/venv/bin/activate && exec gunicorn -w 4 -b 0.0.0.0:$PORT $SSL_CONTEXT app:app'
Restart=always
RestartSec=5
StandardOutput=append:/var/log/akizzz-panel.log
StandardError=append:/var/log/akizzz-panel.log
SyslogIdentifier=akizzz-panel

[Install]
WantedBy=multi-user.target
EOL

echo "Enabling the service to start on boot..."
sudo systemctl daemon-reload
sudo systemctl enable akizzz-panel
sudo systemctl start akizzz-panel

# -------- Final messages --------
PROTO="http"
[ -n "$SSL_CONTEXT" ] && PROTO="https"
echo ""
echo "========================================"
echo "   Installation Complete! 🎉"
echo "========================================"
echo "Akizzz-Panel is now running at:"
echo "  $PROTO://$DOMAIN:$PORT"
[ -z "$SSL_CONTEXT" ] && echo ""
[ -z "$SSL_CONTEXT" ] && echo "⚠️  SSL is disabled (cert generation failed or not present)"
echo ""
echo "Service status: sudo systemctl status akizzz-panel"
echo "View logs: sudo tail -f /var/log/akizzz-panel.log"
echo "========================================"