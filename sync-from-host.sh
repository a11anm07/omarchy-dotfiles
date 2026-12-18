#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_HOME="$HOME/.local/bin"

log() { printf '[sync] %s\n' "$*"; }

sync_file() {
  local src="$1"
  local dst="$2"
  [[ -f "$src" ]] || { log "Skipping missing $src"; return 0; }
  mkdir -p "$(dirname "$dst")"
  cp -L --preserve=mode "$src" "$dst"
}

sync_dir() {
  local src="$1"
  local dst="$2"
  [[ -d "$src" ]] || { log "Skipping missing $src"; return 0; }
  rm -rf "$dst"
  mkdir -p "$dst"
  while IFS= read -r -d '' f; do
    local rel="${f#"$src/"}"
    case "$rel" in
      .git/*|*/.git/*|*.bak*|*.orig|*.rej|*.otf|*.ttf|*.key|.DS_Store|*/.DS_Store|__pycache__/*|*/__pycache__/*)
        continue
        ;;
    esac
    mkdir -p "$(dirname "$dst/$rel")"
    cp -L --preserve=mode "$f" "$dst/$rel"
  done < <(find "$src" -type f -print0)
}

log "Syncing Hyprland configs..."
for f in hyprland.lua bindings.lua input.lua looknfeel.lua cursors.lua; do
  sync_file "$CONFIG_HOME/hypr/$f" "$REPO_DIR/config/hypr/$f"
done
sync_file "$CONFIG_HOME/hypr/monitors.lua" "$REPO_DIR/config/hypr/monitors.lua.example"

# Preserve portable Intel+NVIDIA VA-API guard in tracked hyprland.lua
python3 - "$REPO_DIR/config/hypr/hyprland.lua" <<'EOF'
import sys
p = sys.argv[1]
text = open(p, encoding="utf-8").read()
old = 'hl.env("LIBVA_DRIVER_NAME", "iHD")'
guard = '''local ihd = io.open("/usr/lib/dri/iHD_drv_video.so", "r")
if ihd then
  ihd:close()
  local omarchy_bin = (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/bin/"
  if o.shell_succeeds(o.shell_quote(omarchy_bin .. "omarchy-hw-pci") .. " --class 03 8086:*")
    and not o.shell_succeeds(o.shell_quote(omarchy_bin .. "omarchy-hw-nvidia-display")) then
    hl.env("LIBVA_DRIVER_NAME", "iHD")
  end
end'''
if 'omarchy-hw-nvidia-display' not in text and old in text:
    open(p, "w", encoding="utf-8").write(text.replace(old, guard, 1))
EOF

log "Syncing Omarchy core configs..."
sync_file "$CONFIG_HOME/omarchy/shell.json" "$REPO_DIR/config/omarchy/shell.json"
# Keep only jmihbay.better-lock enabled if both better-lock and max.lock are listed
python3 - "$REPO_DIR/config/omarchy/shell.json" <<'EOF'
import json, sys
p = sys.argv[1]
data = json.load(open(p, encoding="utf-8"))
plugins = data.get("plugins", [])
ids = {entry.get("id") for entry in plugins if isinstance(entry, dict)}
if "jmihbay.better-lock" in ids and "max.lock" in ids:
    data["plugins"] = [e for e in plugins if not (isinstance(e, dict) and e.get("id") == "max.lock")]
    if isinstance(data.get("cloneSourceRestores"), list):
        data["cloneSourceRestores"] = [x for x in data["cloneSourceRestores"] if x != "max.lock"]
        if not data["cloneSourceRestores"]:
            del data["cloneSourceRestores"]
    with open(p, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2)
        fh.write("\n")
EOF

sync_file "$CONFIG_HOME/omarchy/spotlight.json" "$REPO_DIR/config/omarchy/spotlight.json"
sync_file "$CONFIG_HOME/omarchy/defaults/agent" "$REPO_DIR/config/omarchy/defaults/agent"
sync_file "$CONFIG_HOME/omarchy/extensions/omarchy-menu.jsonc" "$REPO_DIR/config/omarchy/extensions/omarchy-menu.jsonc"
sync_file "$CONFIG_HOME/omarchy/hooks/theme-set.d/10-owe-sync" "$REPO_DIR/config/omarchy/hooks/theme-set.d/10-owe-sync"
[[ -f "$REPO_DIR/config/omarchy/hooks/theme-set.d/10-owe-sync" ]] && chmod +x "$REPO_DIR/config/omarchy/hooks/theme-set.d/10-owe-sync"

log "Syncing helper scripts from $BIN_HOME..."
for s in omarchy-theme-picker omarchy-focus-mode flatpak-fzf-install flatpak-fzf-remove; do
  sync_file "$BIN_HOME/$s" "$REPO_DIR/bin/$s"
  [[ -f "$REPO_DIR/bin/$s" ]] && chmod +x "$REPO_DIR/bin/$s"
done

log "Syncing 10 custom max.* plugins..."
for p in max.audio max.bluetooth max.clock max.control-center max.lock max.media max.network max.osd max.power max.workspaces; do
  sync_dir "$CONFIG_HOME/omarchy/plugins/$p" "$REPO_DIR/config/omarchy/plugins/$p"
done

log "Syncing owned themes (excluding overwatch & third-party git themes)..."
for t in mac-dark mac-light gulf-porsche gulf-porsche-dark; do
  sync_dir "$CONFIG_HOME/omarchy/themes/$t" "$REPO_DIR/config/omarchy/themes/$t"
done

log "Syncing fonts, terminal, btop, browser flags, nvim, and macOS-hypr cursor..."
sync_file "$CONFIG_HOME/fontconfig/conf.d/99-sf-pro-sans.conf" "$REPO_DIR/config/fontconfig/conf.d/99-sf-pro-sans.conf"
sync_file "$CONFIG_HOME/uwsm/env.d/99-sf-pro-menu.conf" "$REPO_DIR/config/uwsm/env.d/99-sf-pro-menu.conf"
sync_file "$CONFIG_HOME/foot/foot.ini" "$REPO_DIR/config/foot/foot.ini"
sync_file "$CONFIG_HOME/btop/btop.conf" "$REPO_DIR/config/btop/btop.conf"
sync_file "$CONFIG_HOME/chromium-flags.conf" "$REPO_DIR/config/chromium-flags.conf"
sync_file "$CONFIG_HOME/spotify-flags.conf" "$REPO_DIR/config/spotify-flags.conf"
sync_file "$CONFIG_HOME/helium-browser-flags.conf" "$REPO_DIR/config/helium-browser-flags.conf"
sync_file "$CONFIG_HOME/nvim/lua/plugins/lualine-transparent.lua" "$REPO_DIR/config/nvim/lua/plugins/lualine-transparent.lua"
sync_file "$CONFIG_HOME/nvim/lua/config/remote_clipboard.lua" "$REPO_DIR/config/nvim/lua/config/remote_clipboard.lua"
sync_dir "$DATA_HOME/icons/macOS-hypr" "$REPO_DIR/icons/macOS-hypr"

SPOT_DIR="$CONFIG_HOME/omarchy/plugins/io.github.maajix.spotlight"
if [[ -d "$SPOT_DIR/.git" ]]; then
  patch_tmp="$(mktemp)"
  trap 'rm -f "${patch_tmp:-}"' EXIT INT TERM
  git -C "$SPOT_DIR" -c diff.mnemonicPrefix=false -c diff.noprefix=false \
    diff -- Spotlight.qml ui/panels/PreviewPane.qml > "$patch_tmp"
  if [[ -s "$patch_tmp" ]]; then
    install -m 0644 "$patch_tmp" "$REPO_DIR/patches/spotlight-sharp-icons.patch"
    log "Updated patches/spotlight-sharp-icons.patch."
  fi
  rm -f "$patch_tmp"
  trap - EXIT INT TERM
fi

log "Sync complete. Repo status:"
git -C "$REPO_DIR" status --short
