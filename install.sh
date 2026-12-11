#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_HOME="$HOME/.local/bin"
BACKUP_ROOT="$CONFIG_HOME/omarchy/backups"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/dotfiles-$TIMESTAMP"

DRY_RUN=0
SKIP_DOWNLOADS=0
WITH_MONITORS=0
NO_RELOAD=0
BACKED_UP=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Install Max's Omarchy dotfiles, themes, macOS bar plugins, helper scripts,
fonts, and cursors. Existing files are backed up before being overwritten.

Options:
  --dry-run         Show what would be done without changing anything
  --skip-downloads  Skip third-party git plugins/themes, SF Pro, and XCursor downloads
  --with-monitors   Also install config/hypr/monitors.lua.example -> ~/.config/hypr/monitors.lua
  --no-reload       Skip fc-cache, gsettings, theme apply, Hyprland reload, and shell restart
  -h, --help        Show this help message
EOF
}

while (( $# > 0 )); do
  case "$1" in
    --dry-run)        DRY_RUN=1 ;;
    --skip-downloads) SKIP_DOWNLOADS=1 ;;
    --with-monitors)  WITH_MONITORS=1 ;;
    --no-reload)      NO_RELOAD=1 ;;
    -h|--help)        usage; exit 0 ;;
    *)                echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
  shift
done

log() { printf '[dotfiles] %s\n' "$*"; }

install_file() {
  local src="$1"
  local dst="$2"
  local rel_backup="$3"

  if [[ -f "$dst" && ! -L "$dst" ]] && cmp -s "$src" "$dst" && { [[ -x "$src" && -x "$dst" ]] || [[ ! -x "$src" && ! -x "$dst" ]]; }; then
    return 0
  fi

  if (( DRY_RUN )); then
    if [[ -e "$dst" || -L "$dst" ]]; then
      log "[dry-run] backup & copy $dst"
    else
      log "[dry-run] copy $dst"
    fi
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    mkdir -p "$(dirname "$BACKUP_DIR/$rel_backup")"
    cp -a "$dst" "$BACKUP_DIR/$rel_backup"
    BACKED_UP=1
  fi

  mkdir -p "$(dirname "$dst")"
  local mode="0644"
  [[ -x "$src" ]] && mode="0755"
  install -m "$mode" "$src" "$dst"
}

log "Installing tracked configs into $CONFIG_HOME (deferring shell.json until plugins are ready)..."
while IFS= read -r -d '' src; do
  rel="${src#"$REPO_DIR/config/"}"
  [[ "$rel" == "hypr/monitors.lua.example" || "$rel" == "omarchy/shell.json" ]] && continue
  install_file "$src" "$CONFIG_HOME/$rel" "config/$rel"
done < <(find "$REPO_DIR/config" -type f -print0 | sort -z)

if (( WITH_MONITORS )); then
  install_file \
    "$REPO_DIR/config/hypr/monitors.lua.example" \
    "$CONFIG_HOME/hypr/monitors.lua" \
    "config/hypr/monitors.lua"
else
  log "Skipping hypr/monitors.lua (pass --with-monitors to install laptop 1.25x scale template)."
fi

log "Installing helper scripts into $BIN_HOME..."
while IFS= read -r -d '' src; do
  rel="${src#"$REPO_DIR/bin/"}"
  install_file "$src" "$BIN_HOME/$rel" "bin/$rel"
done < <(find "$REPO_DIR/bin" -type f -print0 | sort -z)

log "Installing bundled macOS-hypr cursor theme..."
while IFS= read -r -d '' src; do
  rel="${src#"$REPO_DIR/icons/"}"
  install_file "$src" "$DATA_HOME/icons/$rel" "icons/$rel"
done < <(find "$REPO_DIR/icons" -type f -print0 | sort -z)

if (( ! SKIP_DOWNLOADS )); then
  shell_live=0
  if command -v omarchy-shell >/dev/null 2>&1 && omarchy-shell -q shell ping >/dev/null 2>&1; then
    shell_live=1
  fi

  # Third-party Omarchy plugins (use live `omarchy plugin add` when shell is up,
  # or validated git clone when bootstrapping headless over TTY/SSH).
  while read -r id url; do
    [[ -z "${id:-}" || "$id" == \#* ]] && continue
    target="$CONFIG_HOME/omarchy/plugins/$id"
    if [[ -d "$target" ]]; then
      log "Plugin already installed: $id"
    elif (( DRY_RUN )); then
      log "[dry-run] install plugin $id ($url)"
    elif (( shell_live )) && command -v omarchy >/dev/null 2>&1 && [[ "$CONFIG_HOME" == "$HOME/.config" ]]; then
      log "Installing plugin $id via omarchy plugin add..."
      omarchy plugin add "$url" --yes
    else
      log "Installing plugin $id (headless clone)..."
      if command -v omarchy-git-url-check >/dev/null 2>&1; then
        omarchy-git-url-check "$url"
      fi
      tmp_plug="$(mktemp -d)"
      git clone -- "$url" "$tmp_plug/$id"
      if command -v omarchy-plugin-validate >/dev/null 2>&1; then
        omarchy-plugin-validate "$tmp_plug/$id"
      fi
      mkdir -p "$CONFIG_HOME/omarchy/plugins"
      mv "$tmp_plug/$id" "$target"
      rm -rf "$tmp_plug"
    fi
  done < "$REPO_DIR/manifests/plugins.txt"

  # Third-party Omarchy themes (clone directly instead of `omarchy theme install`,
  # which unconditionally activates each cloned theme and breaks --no-reload).
  while read -r slug url; do
    [[ -z "${slug:-}" || "$slug" == \#* ]] && continue
    target="$CONFIG_HOME/omarchy/themes/$slug"
    if [[ -d "$target" ]]; then
      log "Theme already installed: $slug"
    elif (( DRY_RUN )); then
      log "[dry-run] clone theme $slug ($url)"
    else
      log "Cloning theme $slug..."
      if command -v omarchy-git-url-check >/dev/null 2>&1; then
        omarchy-git-url-check "$url"
      fi
      mkdir -p "$CONFIG_HOME/omarchy/themes"
      git clone -- "$url" "$target"
    fi
  done < "$REPO_DIR/manifests/themes.txt"

  # Apply Spotlight sharp-icons patch idempotently
  SPOT_DIR="$CONFIG_HOME/omarchy/plugins/io.github.maajix.spotlight"
  SPOT_PATCH="$REPO_DIR/patches/spotlight-sharp-icons.patch"
  if [[ -f "$SPOT_PATCH" ]]; then
    if [[ -d "$SPOT_DIR/.git" ]]; then
      if git -C "$SPOT_DIR" apply --reverse --check "$SPOT_PATCH" >/dev/null 2>&1; then
        log "Spotlight sharpness patch already applied."
      elif git -C "$SPOT_DIR" apply --check "$SPOT_PATCH" >/dev/null 2>&1; then
        if (( DRY_RUN )); then
          log "[dry-run] git -C $SPOT_DIR apply $SPOT_PATCH"
        else
          git -C "$SPOT_DIR" apply "$SPOT_PATCH"
          log "Applied Spotlight sharpness patch."
        fi
      else
        log "Warning: Spotlight patch did not match upstream HEAD cleanly; skipping patch."
      fi
    elif (( DRY_RUN )); then
      log "[dry-run] apply Spotlight sharpness patch after installing io.github.maajix.spotlight"
    fi
  fi

  # Download SF Pro Text & Display OTFs locally
  SF_DIR="$DATA_HOME/fonts/SF-Pro"
  SF_BASE="https://raw.githubusercontent.com/sahibjotsaggu/San-Francisco-Pro-Fonts/master"
  SF_FILES=(
    SF-Pro-Text-Regular.otf
    SF-Pro-Text-RegularItalic.otf
    SF-Pro-Text-Medium.otf
    SF-Pro-Text-MediumItalic.otf
    SF-Pro-Text-Semibold.otf
    SF-Pro-Text-SemiboldItalic.otf
    SF-Pro-Text-Bold.otf
    SF-Pro-Text-BoldItalic.otf
    SF-Pro-Display-Regular.otf
    SF-Pro-Display-Medium.otf
    SF-Pro-Display-Semibold.otf
    SF-Pro-Display-Bold.otf
  )
  if (( DRY_RUN )); then
    log "[dry-run] ensure SF Pro OTFs exist in $SF_DIR"
  else
    mkdir -p "$SF_DIR"
    for f in "${SF_FILES[@]}"; do
      if [[ ! -s "$SF_DIR/$f" ]]; then
        log "Downloading $f..."
        curl -fsSL "$SF_BASE/$f" -o "$SF_DIR/$f.tmp"
        mv "$SF_DIR/$f.tmp" "$SF_DIR/$f"
      fi
    done
  fi

  # Download apple_cursor v2.0.1 macOS XCursor theme
  if [[ -d "$DATA_HOME/icons/macOS/cursors" ]]; then
    log "macOS XCursor theme already installed."
  elif (( DRY_RUN )); then
    log "[dry-run] download ful1e5/apple_cursor v2.0.1 macOS.tar.xz into $DATA_HOME/icons/"
  else
    log "Downloading macOS XCursor theme (ful1e5/apple_cursor v2.0.1)..."
    tmp_cur="$(mktemp -d)"
    trap 'rm -rf "${tmp_cur:-}"' EXIT INT TERM
    curl -fsSL "https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS.tar.xz" -o "$tmp_cur/macOS.tar.xz"
    mkdir -p "$DATA_HOME/icons"
    tar -xJf "$tmp_cur/macOS.tar.xz" -C "$DATA_HOME/icons"
    rm -rf "$tmp_cur"
    trap - EXIT INT TERM
  fi
fi

# Install shell.json last so the running shell never reads references to
# plugins that haven't been cloned yet.
install_file \
  "$REPO_DIR/config/omarchy/shell.json" \
  "$CONFIG_HOME/omarchy/shell.json" \
  "config/omarchy/shell.json"

if (( ! NO_RELOAD && ! DRY_RUN )); then
  command -v fc-cache >/dev/null 2>&1 && fc-cache -f
  if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    systemctl --user set-environment OMARCHY_MENU_FONT="SF Pro Text" || true
  fi
  if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]] && command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface font-name "SF Pro Text 11" || true
  fi
  if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
    # Propagate OMARCHY_MENU_FONT into Hyprland's own env (which omarchy-restart-shell inherits)
    hyprctl eval 'hl.env("OMARCHY_MENU_FONT", "SF Pro Text", true)' >/dev/null 2>&1 || true
    hyprctl reload >/dev/null 2>&1 || true
    hyprctl setcursor macOS-hypr 24 >/dev/null 2>&1 || true
  fi
  if command -v omarchy >/dev/null 2>&1; then
    if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
      omarchy theme set "Mac Dark" || true
      omarchy restart shell || true
    else
      OMARCHY_THEME_HEADLESS=1 omarchy theme set "Mac Dark" || true
    fi
  fi
fi

if (( BACKED_UP )); then
  log "Previous files backed up to: $BACKUP_DIR"
fi
log "Done!"
