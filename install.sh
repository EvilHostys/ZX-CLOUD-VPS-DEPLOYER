#!/usr/bin/env bash
set -euo pipefail

# ZX-CLOUD installer tuned for:
# - 1.requirements.txt
# - 2.bot.py
# - 3..env   (this will be normalized to .env)
#
# Repo: EvilHostys/ZX-CLOUD-VPS-DEPLOYER
# Usage:
#   bash <(curl -s https://raw.githubusercontent.com/EvilHostys/ZX-CLOUD-VPS-DEPLOYER/main/install.sh)
#   OR specify filenames:
#   bash <(curl -s https://raw.githubusercontent.com/EvilHostys/ZX-CLOUD-VPS-DEPLOYER/main/install.sh) 1.requirements.txt 2.bot.py 3..env

BASE="https://raw.githubusercontent.com/EvilHostys/ZX-CLOUD-VPS-DEPLOYER/main"
TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

# destination layout (adjust if you prefer different paths)
APP_DIR="/opt/zxcloud"
CONF_DIR="/etc/zxcloud"
BIN_DIR="$APP_DIR"

mkdir -p "$APP_DIR" "$CONF_DIR"

# default file list (can be overridden by CLI args)
if [ "$#" -gt 0 ]; then
  FILES=("$@")
else
  FILES=(
    "1.requirements.txt"
    "2.bot.py"
    "3..env"
  )
fi

downloaded=0
for f in "${FILES[@]}"; do
  # normalize accidental double-dot env: "..env" -> ".env" or "3..env" -> ".env" if user used that form
  # keep basename for output
  name="$(basename "$f")"
  # if name contains leading dots like ..env, convert to single leading dot
  if [[ "$name" =~ ^\.\.+ ]]; then
    name=".$(echo "$name" | sed 's/^\.\+//')"
  fi
  # if name contains numeric prefix like "1.requirements.txt" keep it (use same name)
  url="$BASE/$f"

  echo "Downloading $f -> $name from: $url"

  tmpfile="$TMPDIR/$(basename "$f")"
  if curl -fsSL "$url" -o "$tmpfile"; then
    # choose destination by file type/name
    case "$name" in
      *.py)
        out="$BIN_DIR/$name"
        ;;
      *.txt)
        out="$APP_DIR/$name"
        ;;
      .env|env)
        out="$CONF_DIR/.env"
        ;;
      *)
        out="$APP_DIR/$name"
        ;;
    esac

    # ensure parent dir
    mkdir -p "$(dirname "$out")"
    install -m 644 "$tmpfile" "$out"
    # if it's a python script, make executable
    if [[ "$out" == *.py ]]; then
      chmod 755 "$out"
    fi

    echo "  -> installed: $out"
    downloaded=$((downloaded+1))
  else
    echo "  ! failed to download $url — skipping."
  fi
done

echo
echo "Done. Downloaded $downloaded file(s)."
echo "Bot script: $BIN_DIR/2.bot.py (if present)"
echo "Requirements: $APP_DIR/1.requirements.txt"
echo "Environment file: $CONF_DIR/.env"
echo
cat <<'INSTR'
Next recommended steps (example):
  # create a python venv (optional but recommended)
  sudo mkdir -p /opt/zxcloud
  sudo chown "$(whoami)":"$(whoami)" /opt/zxcloud
  cd /opt/zxcloud
  python3 -m venv venv
  source venv/bin/activate
  pip install --upgrade pip
  pip install -r 1.requirements.txt

  # run bot
  python3 2.bot.py

Security reminder:
  Running remote installers executes code from the network. Only run this from trusted sources.
  Safer flow:
    curl -fsSL <raw_url>/install.sh -o install.sh
    less install.sh   # inspect before running
    bash install.sh
INSTR
