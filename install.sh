#!/usr/bin/env bash
set -euo pipefail

# AlfredShell installer for Hyprland + Quickshell
# Usage:
#   ./install.sh [--yes] [--no-deps] [--link] [--no-matugen]

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"

AUTO_YES=0
INSTALL_DEPS=1
USE_SYMLINK=0
SETUP_MATUGEN=1

for arg in "$@"; do
    case "$arg" in
        -y|--yes)       AUTO_YES=1 ;;
        --no-deps)      INSTALL_DEPS=0 ;;
        --link)         USE_SYMLINK=1 ;;
        --no-matugen)   SETUP_MATUGEN=0 ;;
        -h|--help)
            cat <<'EOF'
AlfredShell installer

Options:
  -y, --yes       Non-interactive mode (accept prompts automatically)
  --no-deps       Skip installing system/AUR packages
  --link          Symlink repo directory to ~/.config/quickshell instead of copying
  --no-matugen    Skip configuring the Matugen color template
  -h, --help      Show this help message
EOF
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

info()  { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32m[OK]\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
err()   { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*"; }

confirm() {
    local prompt="$1"
    if [[ "$AUTO_YES" -eq 1 ]]; then
        return 0
    fi
    read -r -p "$prompt [y/N] " reply
    [[ "$reply" =~ ^[Yy]$ ]]
}

check_requirements() {
    if [[ "$(uname -s)" != "Linux" ]]; then
        err "AlfredShell only supports Linux (Wayland + Hyprland)."
        exit 1
    fi

    if command -v hyprctl >/dev/null 2>&1; then
        local ver
        ver="$(hyprctl version 2>/dev/null | head -n1 || true)"
        info "Detected: ${ver:-Hyprland}"
    else
        warn "Hyprland (hyprctl) was not found in PATH. AlfredShell targets Hyprland 0.57+ (Lua config API)."
    fi
}

install_packages_arch() {
    local core_pkgs=(
        wl-clipboard
        libpulse
        wireplumber
        networkmanager
        bluez-utils
        grim
        slurp
        playerctl
        ffmpeg
        python
        python-pillow
        cava
        cliphist
        brightnessctl
        power-profiles-daemon
        hypridle
        wtype
        noto-fonts
        inter-font
    )

    local aur_pkgs=(
        quickshell
        awww
        matugen
        satty
        ttf-material-symbols-variable
    )

    local missing_core=()
    for pkg in "${core_pkgs[@]}"; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            missing_core+=("$pkg")
        fi
    done

    if [[ "${#missing_core[@]}" -gt 0 ]]; then
        info "Missing official repo packages: ${missing_core[*]}"
        if confirm "Install missing official packages with sudo pacman?"; then
            sudo pacman -S --needed "${missing_core[@]}"
        else
            warn "Skipped installing official packages."
        fi
    else
        ok "All core official repo packages are already installed."
    fi

    local aur_helper=""
    if command -v paru >/dev/null 2>&1; then
        aur_helper="paru"
    elif command -v yay >/dev/null 2>&1; then
        aur_helper="yay"
    fi

    local missing_aur=()
    for pkg in "${aur_pkgs[@]}"; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            missing_aur+=("$pkg")
        fi
    done

    if [[ "${#missing_aur[@]}" -gt 0 ]]; then
        if [[ -n "$aur_helper" ]]; then
            info "Missing optional/AUR packages: ${missing_aur[*]}"
            if confirm "Install them with $aur_helper?"; then
                "$aur_helper" -S --needed "${missing_aur[@]}" || warn "Some AUR packages failed to install. You can install them manually later."
            else
                warn "Skipped AUR packages."
            fi
        else
            warn "No AUR helper (paru/yay) found. Please install manually if needed: ${missing_aur[*]}"
        fi
    else
        ok "All AUR/extra packages are already installed."
    fi

    info "Font note: Default UI font is 'Google Sans' (falls back gracefully to 'Inter' / 'Noto Sans')."
    info "Icon note: Icons require 'Material Symbols Rounded' (e.g. ttf-material-symbols-variable)."
    info "Optional Persian font: 'ttf-vazirmatn'. Optional file search: 'baloo'. Optional annotation alt: 'swappy'."
}

install_deps() {
    if [[ "$INSTALL_DEPS" -eq 0 ]]; then
        info "Skipping dependency installation (--no-deps)."
        return 0
    fi

    if command -v pacman >/dev/null 2>&1; then
        install_packages_arch
    else
        warn "Non-Arch distro detected. Please install these packages using your package manager:"
        cat <<'EOF'
  Required:
    quickshell (0.3+), hyprland (0.57+), wl-clipboard, python3, pipewire/wireplumber, libpulse (pactl)
  Recommended:
    networkmanager (nmcli), bluez-utils (bluetoothctl), grim, slurp, playerctl, ffmpeg,
    python-pillow, cava, cliphist, wtype, awww, matugen, hypridle, brightnessctl,
    power-profiles-daemon, satty (or swappy), baloo (baloosearch6)
  Fonts:
    Material Symbols Rounded (required for icons), Google Sans / Inter / Noto Sans (UI)
EOF
    fi
}

install_shell_files() {
    local real_repo real_target
    real_repo="$(realpath "$REPO_DIR")"
    mkdir -p "$(dirname "$TARGET_DIR")"

    if [[ -e "$TARGET_DIR" || -L "$TARGET_DIR" ]]; then
        real_target="$(realpath "$TARGET_DIR")"
    else
        real_target=""
    fi

    if [[ "$real_repo" == "$real_target" ]]; then
        ok "Already running from $TARGET_DIR — skipping file copy."
    else
        if [[ -e "$TARGET_DIR" || -L "$TARGET_DIR" ]]; then
            local ts backup_path saved_config=""
            ts="$(date +%Y%m%d_%H%M%S)"
            backup_path="${TARGET_DIR}.bak.${ts}"
            info "Existing config found at $TARGET_DIR."
            if [[ -f "$TARGET_DIR/config.json" ]] && [[ "$USE_SYMLINK" -eq 0 ]]; then
                saved_config="$(mktemp)"
                cp "$TARGET_DIR/config.json" "$saved_config"
            fi
            mv "$TARGET_DIR" "$backup_path"
            ok "Backed up existing config to $backup_path"

            if [[ "$USE_SYMLINK" -eq 1 ]]; then
                ln -s "$real_repo" "$TARGET_DIR"
                ok "Symlinked $TARGET_DIR -> $real_repo"
                return 0
            fi

            mkdir -p "$TARGET_DIR"
            cp -a "$real_repo"/. "$TARGET_DIR"/
            rm -rf "$TARGET_DIR/.git" "$TARGET_DIR/assets/screenshots" "$TARGET_DIR/backups"
            find "$TARGET_DIR" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true

            if [[ -n "$saved_config" ]]; then
                if confirm "Keep your previous config.json?"; then
                    mv "$saved_config" "$TARGET_DIR/config.json"
                    ok "Restored previous config.json"
                else
                    rm -f "$saved_config" "$TARGET_DIR/config.json"
                    info "Fresh install selected — First-Run Wizard will open on launch."
                fi
            fi
        else
            if [[ "$USE_SYMLINK" -eq 1 ]]; then
                ln -s "$real_repo" "$TARGET_DIR"
                ok "Symlinked $TARGET_DIR -> $real_repo"
                return 0
            fi

            mkdir -p "$TARGET_DIR"
            cp -a "$real_repo"/. "$TARGET_DIR"/
            rm -rf "$TARGET_DIR/.git" "$TARGET_DIR/assets/screenshots" "$TARGET_DIR/backups"
            find "$TARGET_DIR" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
        fi
        ok "Installed AlfredShell to $TARGET_DIR"
    fi

    # Ensure helper scripts are executable
    if [[ -d "$TARGET_DIR/services/scripts" ]]; then
        chmod +x "$TARGET_DIR"/services/scripts/*.sh "$TARGET_DIR"/services/scripts/*.py 2>/dev/null || true
        ok "Set executable permissions on helper scripts."
    fi
}

setup_matugen() {
    if [[ "$SETUP_MATUGEN" -eq 0 ]]; then
        info "Skipping Matugen template setup (--no-matugen)."
        return 0
    fi

    local tpl_src="$REPO_DIR/assets/matugen-quickshell.json"
    local matugen_dir="${XDG_CONFIG_HOME:-$HOME/.config}/matugen"
    local tpl_dst="$matugen_dir/templates/quickshell.json"
    local cfg_dst="$matugen_dir/config.toml"

    if [[ ! -f "$tpl_src" ]]; then
        warn "Matugen template not found at $tpl_src; skipping."
        return 0
    fi

    mkdir -p "$matugen_dir/templates"
    if [[ ! -f "$tpl_dst" ]]; then
        cp "$tpl_src" "$tpl_dst"
        ok "Installed Matugen template at $tpl_dst"
    else
        info "Matugen template already exists at $tpl_dst (leaving untouched)."
    fi

    if [[ ! -f "$cfg_dst" ]]; then
        cat > "$cfg_dst" <<'EOF'
[config]

[templates.quickshell]
input_path = "~/.config/matugen/templates/quickshell.json"
output_path = "~/.config/quickshell/generated/colors.json"
EOF
        ok "Created $cfg_dst with AlfredShell template."
    elif ! grep -q '\[templates\.quickshell\]' "$cfg_dst"; then
        cat >> "$cfg_dst" <<'EOF'

[templates.quickshell]
input_path = "~/.config/matugen/templates/quickshell.json"
output_path = "~/.config/quickshell/generated/colors.json"
EOF
        ok "Added [templates.quickshell] to $cfg_dst"
    else
        info "[templates.quickshell] is already configured in $cfg_dst"
    fi
}

print_next_steps() {
    cat <<'EOF'

────────────────────────────────────────────────────────────────────
  AlfredShell installation complete!
────────────────────────────────────────────────────────────────────

Next steps:
  1. Start AlfredShell now:
       qs kill 2>/dev/null || true; nohup qs >/dev/null 2>&1 &

  2. Add autostart & keybinds to ~/.config/hypr/hyprland.lua
     (see README.md for the full IPC command list).

  3. On a fresh install without config.json, the First-Run Wizard
     opens automatically to configure city, theme, wallpaper, and bar.

  4. Open Settings anytime via:
       qs ipc call settings toggle
     Or inspect all available IPC commands via:
       qs ipc show

EOF

    if command -v qs >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        if confirm "Start/restart AlfredShell now?"; then
            qs kill >/dev/null 2>&1 || true
            sleep 0.3
            nohup qs >/dev/null 2>&1 &
            ok "AlfredShell launched!"
        fi
    fi
}

check_requirements
install_deps
install_shell_files
setup_matugen
print_next_steps
