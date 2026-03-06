#!/usr/bin/env bash
# Google Workspace CLI (gws) - Setup Script
# Run this script after obtaining your OAuth credentials from Google Cloud Console

set -e

CONFIG_DIR="$HOME/.config/gws"
mkdir -p "$CONFIG_DIR"

echo ""
echo "=========================================="
echo "  Google Workspace CLI - Setup"
echo "=========================================="
echo ""

# Check if gws is installed
if ! command -v gws &>/dev/null; then
  echo "[ERROR] gws not found. Installing..."
  npm install -g @googleworkspace/cli --ignore-scripts
  # Copy binary
  curl -L "https://github.com/googleworkspace/cli/releases/download/v0.6.0/gws-x86_64-unknown-linux-gnu.tar.gz" -o /tmp/gws.tar.gz
  tar -xzf /tmp/gws.tar.gz -C /tmp/
  cp /tmp/gws-x86_64-unknown-linux-gnu/gws /usr/local/bin/gws
  chmod +x /usr/local/bin/gws
  echo "[OK] gws installed: $(gws --version)"
else
  echo "[OK] gws found: $(gws --version)"
fi

echo ""
echo "=========================================="
echo "  STEP 1: Google Cloud OAuth Credentials"
echo "=========================================="
echo ""
echo "You need a client_secret.json from Google Cloud Console."
echo ""
echo "Steps to create credentials:"
echo "  1. Go to: https://console.cloud.google.com/"
echo "  2. Create or select a project"
echo "  3. Go to: APIs & Services > OAuth consent screen"
echo "     - User type: External"
echo "     - Fill app name, support email"
echo "     - Add your email as a Test user"
echo "  4. Go to: APIs & Services > Credentials"
echo "     - Click: Create Credentials > OAuth client ID"
echo "     - Application type: Desktop app"
echo "     - Download the JSON file"
echo "  5. Enable required APIs:"
echo "     - Gmail API"
echo "     - Google Drive API"
echo "     - Google Calendar API"
echo "     - Google Sheets API"
echo "     - Google Docs API"
echo ""

if [ -f "$CONFIG_DIR/client_secret.json" ]; then
  echo "[OK] client_secret.json already present at $CONFIG_DIR/client_secret.json"
else
  echo "Place your downloaded JSON file at:"
  echo "  $CONFIG_DIR/client_secret.json"
  echo ""
  read -r -p "Press Enter once you've placed the file to continue with authentication..."
fi

echo ""
echo "=========================================="
echo "  STEP 2: Authenticate"
echo "=========================================="
echo ""
echo "Running: gws auth login"
echo "(A browser window will open for Google login)"
echo ""
gws auth login

echo ""
echo "=========================================="
echo "  Setup Complete!"
echo "=========================================="
echo ""
echo "Try these commands:"
echo "  gws drive files list"
echo "  gws gmail messages list --userId=me"
echo "  gws calendar calendarList list"
echo ""
