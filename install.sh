#!/usr/bin/env bash

# ==============================================================================
# 🛠️ Gaminization Dotfiles 1-Shot Automated Setup Script
# ==============================================================================
# This script deploys all application configurations, shell dotfiles, 
# custom executable scripts, and visual assets, and interactively configures 
# your login credentials and local secrets.
# ==============================================================================

set -e

# --- Color Formatting ---
BOLD="\033[1m"
GREEN="\033[0;32m"
CYAN="\033[0;36m"
YELLOW="\033[1;33m"
BLUE="\033[0;34m"
RED="\033[0;31m"
RESET="\033[0m"

log_info() {
    echo -e "${CYAN}ℹ️  [INFO]${RESET} $1"
}

log_success() {
    echo -e "${GREEN}✅ [SUCCESS]${RESET} $1"
}

log_warn() {
    echo -e "${YELLOW}⚠️  [WARNING]${RESET} $1"
}

log_step() {
    echo -e "\n${BOLD}${BLUE}==> $1${RESET}"
}

# --- Resolve Dotfiles Directory ---
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="$HOME/.dotfiles_backup_${BACKUP_TIMESTAMP}"
SECRETS_FILE="$HOME/.config/dotfiles_secrets.env"

echo -e "${BOLD}${CYAN}"
echo "  ____                 _       _          _ _             "
echo " / ___| __ _ _ __ ___ (_)_ __ (_)______ _| | |_ ___  _ __ "
echo "| |  _ / _\` | '_ \` _ \| | '_ \| |_  / _\` | | __/ _ \| '__|"
echo "| |_| | (_| | | | | | | | | | | |/ / (_| | | || (_) | |   "
echo " \____|\__,_|_| |_| |_|_|_| |_|_/___\__,_|_|\__\___/|_|   "
echo -e "${RESET}"
echo -e "${BOLD}Starting 1-Shot Dotfiles Installation...${RESET}\n"

# --- Load Existing Local Secrets Cache if Present ---
if [ -f "$SECRETS_FILE" ]; then
    log_info "Loading cached local credentials from ${SECRETS_FILE}"
    # shellcheck disable=SC1090
    source "$SECRETS_FILE"
fi

# --- 1. Target Directory Preparation ---
log_step "Creating Target Directories"
mkdir -p "$HOME/.config"
mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/Pictures/screenshots"
log_success "Target directories initialized."

# --- 2. Safe Configuration Backup ---
log_step "Checking & Backing Up Pre-existing Configurations"
CONFIG_ITEMS=("qtile" "kitty" "dunst" "fish" "neofetch" "cava" "peaclock" "spotifyd" "spotify-tui" "lxsession-default-apps" "nitrogen")

for item in "${CONFIG_ITEMS[@]}"; do
    if [ -e "$HOME/.config/$item" ] && [ ! -L "$HOME/.config/$item" ]; then
        log_warn "Existing ~/.config/$item detected. Backing up..."
        mkdir -p "$BACKUP_DIR/.config"
        mv "$HOME/.config/$item" "$BACKUP_DIR/.config/"
    fi
done

# Backup shell profiles if they are regular files
SHELL_PROFILES=(".bashrc" ".zshrc" ".xinitrc" ".xprofile" ".Xresources")
for profile in "${SHELL_PROFILES[@]}"; do
    if [ -f "$HOME/$profile" ] && [ ! -L "$HOME/$profile" ]; then
        log_warn "Existing ~/$profile detected. Backing up..."
        mkdir -p "$BACKUP_DIR/shell"
        mv "$HOME/$profile" "$BACKUP_DIR/"
    fi
done

if [ -d "$BACKUP_DIR" ]; then
    log_success "Pre-existing configs safely backed up to: ${BACKUP_DIR}"
else
    log_info "No conflicting configurations found. Skipping backup."
fi

# --- 3. Deploy Application Configurations (.config/) ---
log_step "Deploying Application Configurations (.config/)"
cp -rf "$DOTFILES_DIR/.config/"* "$HOME/.config/"
log_success "Application configurations deployed to ~/.config/"

# Ensure Qtile status icons exist in ~/.config/qtile/icons/
mkdir -p "$HOME/.config/qtile/icons"
if [ -d "$DOTFILES_DIR/assets/icons" ]; then
    cp -rf "$DOTFILES_DIR/assets/icons/"* "$HOME/.config/qtile/icons/"
    log_success "Qtile bar icons deployed."
fi

# --- 4. Deploy Executable Scripts (bin/) ---
log_step "Deploying Custom Executable Scripts (bin/ -> ~/.local/bin/)"
chmod +x "$DOTFILES_DIR/bin/"* 2>/dev/null || true
cp -rf "$DOTFILES_DIR/bin/"* "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/"* 2>/dev/null || true
log_success "Executable scripts deployed to ~/.local/bin/"

# --- 5. Deploy Shell & X11 Dotfiles (shell/) ---
log_step "Deploying Shell & X11 Dotfiles"
DEPLOY_SHELL=false
for arg in "$@"; do
    if [ "$arg" == "--shell" ] || [ "$arg" == "--force-shell" ]; then
        DEPLOY_SHELL=true
    fi
done

if [ "$DEPLOY_SHELL" = true ]; then
    log_info "Deploying shell profiles from repository..."
    cp -f "$DOTFILES_DIR/shell/.bashrc" "$HOME/.bashrc"
    cp -f "$DOTFILES_DIR/shell/.zshrc" "$HOME/.zshrc" 2>/dev/null || true
    cp -f "$DOTFILES_DIR/shell/.xinitrc" "$HOME/.xinitrc" 2>/dev/null || true
    cp -f "$DOTFILES_DIR/shell/.xprofile" "$HOME/.xprofile" 2>/dev/null || true
    cp -f "$DOTFILES_DIR/shell/.Xresources" "$HOME/.Xresources" 2>/dev/null || true
    log_success "Shell & X11 profiles deployed."
else
    log_info "Preserving your existing host shell profiles (~/.bashrc). Use --shell to override."
fi

# --- 7. Interactive Credentials & Account Setup ---
log_step "Account Logins & Personal Credentials Setup"

# Determine if we can run interactive prompts
INTERACTIVE=false
for arg in "$@"; do
    if [ "$arg" == "--interactive" ] || [ "$arg" == "-i" ]; then
        INTERACTIVE=true
    fi
done

if [ -t 0 ] && [ -t 1 ] && [ "$1" != "--non-interactive" ] && [ "$1" != "-y" ]; then
    INTERACTIVE=true
fi

if [ "$INTERACTIVE" = true ]; then
    echo -e "${YELLOW}Enter your account credentials to log in automatically upon deployment.${RESET}"
    echo -e "${CYAN}(Press Enter to keep cached value or skip placeholder)${RESET}\n"

    read -rp "Spotify Username [${SPOTIFY_USERNAME:-YOUR_SPOTIFY_USERNAME}]: " input_spotify_user
    SPOTIFY_USERNAME="${input_spotify_user:-${SPOTIFY_USERNAME:-YOUR_SPOTIFY_USERNAME}}"

    read -rsp "Spotify Password [hidden]: " input_spotify_pass
    echo ""
    SPOTIFY_PASSWORD="${input_spotify_pass:-${SPOTIFY_PASSWORD:-YOUR_SPOTIFY_PASSWORD}}"

    read -rp "Spotify API Client ID [${SPOTIFY_CLIENT_ID:-YOUR_SPOTIFY_CLIENT_ID}]: " input_spotify_client_id
    SPOTIFY_CLIENT_ID="${input_spotify_client_id:-${SPOTIFY_CLIENT_ID:-YOUR_SPOTIFY_CLIENT_ID}}"

    read -rsp "Spotify API Client Secret [hidden]: " input_spotify_client_secret
    echo ""
    SPOTIFY_CLIENT_SECRET="${input_spotify_client_secret:-${SPOTIFY_CLIENT_SECRET:-YOUR_SPOTIFY_CLIENT_SECRET}}"

    read -rp "Spotify Device ID [${SPOTIFY_DEVICE_ID:-YOUR_SPOTIFY_DEVICE_ID}]: " input_spotify_device_id
    SPOTIFY_DEVICE_ID="${input_spotify_device_id:-${SPOTIFY_DEVICE_ID:-YOUR_SPOTIFY_DEVICE_ID}}"

    read -rp "Weather Location City [${WEATHER_LOCATION:-Gurgaon}]: " input_weather_location
    WEATHER_LOCATION="${input_weather_location:-${WEATHER_LOCATION:-Gurgaon}}"

    # Save local credentials securely in ~/.config/dotfiles_secrets.env
    cat <<EOF > "$SECRETS_FILE"
# Local Dotfiles Secrets Cache (DO NOT COMMIT)
SPOTIFY_USERNAME="${SPOTIFY_USERNAME}"
SPOTIFY_PASSWORD="${SPOTIFY_PASSWORD}"
SPOTIFY_CLIENT_ID="${SPOTIFY_CLIENT_ID}"
SPOTIFY_CLIENT_SECRET="${SPOTIFY_CLIENT_SECRET}"
SPOTIFY_DEVICE_ID="${SPOTIFY_DEVICE_ID}"
WEATHER_LOCATION="${WEATHER_LOCATION}"
EOF
    chmod 600 "$SECRETS_FILE"
    log_success "Local credentials saved to ${SECRETS_FILE} (mode 600)."
else
    log_info "Non-interactive shell detected. Using environment/cached secrets."
    SPOTIFY_USERNAME="${SPOTIFY_USERNAME:-YOUR_SPOTIFY_USERNAME}"
    SPOTIFY_PASSWORD="${SPOTIFY_PASSWORD:-YOUR_SPOTIFY_PASSWORD}"
    SPOTIFY_CLIENT_ID="${SPOTIFY_CLIENT_ID:-YOUR_SPOTIFY_CLIENT_ID}"
    SPOTIFY_CLIENT_SECRET="${SPOTIFY_CLIENT_SECRET:-YOUR_SPOTIFY_CLIENT_SECRET}"
    SPOTIFY_DEVICE_ID="${SPOTIFY_DEVICE_ID:-YOUR_SPOTIFY_DEVICE_ID}"
    WEATHER_LOCATION="${WEATHER_LOCATION:-Gurgaon}"
fi

# Inject credentials into deployed ~/.config/ files
log_step "Injecting Credentials into Deployed Applications"

# 1. Update ~/.config/spotifyd/spotifyd.conf
if [ -f "$HOME/.config/spotifyd/spotifyd.conf" ]; then
    sed -i "s/username = \"YOUR_SPOTIFY_USERNAME\"/username = \"${SPOTIFY_USERNAME}\"/g" "$HOME/.config/spotifyd/spotifyd.conf"
    sed -i "s/password = \"YOUR_SPOTIFY_PASSWORD\"/password = \"${SPOTIFY_PASSWORD}\"/g" "$HOME/.config/spotifyd/spotifyd.conf"
    log_success "Spotifyd daemon login configured."
fi

# 2. Update ~/.config/spotify-tui/client.yml
if [ -f "$HOME/.config/spotify-tui/client.yml" ]; then
    sed -i "s/client_id: YOUR_SPOTIFY_CLIENT_ID/client_id: ${SPOTIFY_CLIENT_ID}/g" "$HOME/.config/spotify-tui/client.yml"
    sed -i "s/client_secret: YOUR_SPOTIFY_CLIENT_SECRET/client_secret: ${SPOTIFY_CLIENT_SECRET}/g" "$HOME/.config/spotify-tui/client.yml"
    sed -i "s/device_id: YOUR_SPOTIFY_DEVICE_ID/device_id: ${SPOTIFY_DEVICE_ID}/g" "$HOME/.config/spotify-tui/client.yml"
    log_success "Spotify TUI client API keys configured."
fi

# 3. Save WEATHER_LOCATION to local secrets env
if [ "$DEPLOY_SHELL" = true ]; then
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        if [ -f "$rc" ]; then
            if ! grep -q "WEATHER_LOCATION=" "$rc"; then
                echo -e "\nexport WEATHER_LOCATION=\"${WEATHER_LOCATION}\"" >> "$rc"
            else
                sed -i "s/export WEATHER_LOCATION=.*/export WEATHER_LOCATION=\"${WEATHER_LOCATION}\"/g" "$rc"
            fi
        fi
    done
fi
log_success "Qtile Weather location configured (${WEATHER_LOCATION})."

# --- 8. PATH Environment Verification ---
log_step "Verifying PATH Integration"
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    log_info "Adding ~/.local/bin to your current PATH session..."
    export PATH="$HOME/.local/bin:$PATH"
fi

# --- 9. Final Installation Report ---
echo -e "\n${BOLD}${GREEN}==============================================================================${RESET}"
echo -e "${BOLD}${GREEN}🎉 1-SHOT DOTFILES & ACCOUNT SETUP COMPLETE! 🎉${RESET}"
echo -e "${BOLD}${GREEN}==============================================================================${RESET}"
echo -e "${CYAN}Summary of Deployed Components:${RESET}"
echo -e "  • ${BOLD}App Configs${RESET}  : Qtile, Kitty, Dunst, Starship, Cava, Peaclock, Spotifyd, Fish"
echo -e "  • ${BOLD}Logins & Keys${RESET}: Spotifyd & Spotify-TUI logged in automatically"
echo -e "  • ${BOLD}Executables${RESET}  : ~/.local/bin/ (rofi-wifi-menu, changevolume, screenshot, etc.)"
echo -e "  • ${BOLD}Shell Setup${RESET}  : ~/.bashrc, ~/.zshrc, ~/.xinitrc, ~/.xprofile, ~/.Xresources"
if [ -d "$BACKUP_DIR" ]; then
    echo -e "  • ${BOLD}Backup Dir${RESET}   : ${BACKUP_DIR}"
fi
echo -e "\n${YELLOW}To reload your shell environment now, run:${RESET}"
echo -e "  ${BOLD}source ~/.bashrc${RESET}  (or restart your terminal)\n"
