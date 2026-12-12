# Omarchy Dotfiles (`a11anm07/omarchy-dotfiles`)

Personal [Omarchy Linux](https://omarchy.org/) configuration featuring custom macOS-inspired Light & Dark themes, native QML `Shape.CurveRenderer` macOS bar icons, Hyprland macOS Spaces transitions, SF Pro UI typography, and an idempotent copy-with-backup installer.

## Quick Install (on a new Omarchy device)

```bash
git clone https://github.com/a11anm07/omarchy-dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

Preview without changing anything first:

```bash
./install.sh --dry-run
```

### Installer Flags

| Flag | Effect |
|------|--------|
| `--dry-run` | Print planned actions without modifying `~/.config/` or `~/.local/` |
| `--skip-downloads` | Copy tracked configs only (skip third-party plugins/themes, SF Pro, and XCursor downloads) |
| `--with-monitors` | Also install `config/hypr/monitors.lua.example` (`scale = 1.25`) to `~/.config/hypr/monitors.lua` |
| `--no-reload` | Skip `fc-cache`, `gsettings`, theme activation, `hyprctl reload`, and `omarchy restart shell` |

Every overwritten file is automatically backed up to `~/.config/omarchy/backups/dotfiles-<timestamp>/`.

## What's Included

- **Custom Omarchy themes (`config/omarchy/themes/`):**
  - `mac-dark` (`Mac Dark`) & `mac-light` (`Mac Light`) — neutral Apple surfaces, macOS System Blue accents, squircle rounding (`10`, power `3`), soft shadows, 1px hairline borders, frosted overlays, tuned `Papercraft` `icon_*` roles, and curated atmospheric landscape wallpapers.
  - `gulf-porsche` & `gulf-porsche-dark`.
- **Custom Omarchy shell plugins (`config/omarchy/plugins/max.*`):**
  - `max.control-center` — unified macOS-style Control Center (`switch.2` vector icon) with drill-down Wi-Fi, Bluetooth, and Sound controls.
  - `max.power` — rounded white battery pill with centered `11px` black percentage and right-side charging bolt.
  - `max.network`, `max.bluetooth`, `max.audio` — GPU-antialiased `Shape.CurveRenderer` macOS menu bar icons (kept as standalone backups).
  - `max.clock` — right-aligned `SF Pro Text` macOS date/time (`ddd d MMM HH:mm`).
  - `max.workspaces` — active workspace `10px` dot aligned with `SF Pro Text` numerals.
  - `max.lock` — custom lock plugin.
- **Omarchy, Hyprland & helper scripts:**
  - `shell.json`, `spotlight.json`, `defaults/agent`, `extensions/omarchy-menu.jsonc`, `hooks/theme-set.d/10-owe-sync`.
  - `hypr/{hyprland,bindings,input,looknfeel,cursors}.lua` (with Intel `LIBVA_DRIVER_NAME=iHD` guarded against non-Intel & NVIDIA-display machines, and `monitors.lua.example` kept opt-in).
  - `bin/` → `~/.local/bin/`: `omarchy-theme-picker`, `omarchy-focus-mode` (`SUPER + D` DND + Stay-Awake toggle), `flatpak-fzf-install`, `flatpak-fzf-remove` (used by `bindings.lua` and `omarchy-menu.jsonc`).
- **Fonts, cursors, terminal & apps:**
  - `fontconfig/conf.d/99-sf-pro-sans.conf` & `uwsm/env.d/99-sf-pro-menu.conf` (reversible SF Pro UI sans-serif + menu/Spotlight font; keeps `monospace` on `JetBrainsMono Nerd Font`).
  - Bundled GPLv3 `icons/macOS-hypr` Hyprcursor theme; `install.sh` fetches `ful1e5/apple_cursor` v2.0.1 for XCursor.
  - `foot.ini`, `btop.conf`, browser flags (`chromium`, `spotify`, `helium`), and custom Neovim overrides (`lualine-transparent.lua`, `remote_clipboard.lua`).
- **Fetched on install (`manifests/` + `patches/`):**
  - Third-party plugins: `omarchy-spotlight` (+ `patches/spotlight-sharp-icons.patch` for crisp `2×` pixel-snapped icons on fractional displays), `omarchy-better-than-better-lock`, `omapager`.
  - Third-party themes: `dos-moos`, `ghost-pastel`.
  - SF Pro Text & Display OTF fonts (downloaded directly on the target device rather than committed).

## Syncing Changes Back from Your Machine

After tweaking any theme, widget, or config under `~/.config/`:

```bash
cd ~/dotfiles
./sync-from-host.sh
git diff
git add -A && git commit -m "chore: sync dotfiles" && git push
```

## Switching Themes & Rolling Back

- Switch modes anytime: `omarchy theme set "Mac Light"` / `omarchy theme set "Mac Dark"`
- Cycle wallpapers: `omarchy theme bg next`
- Restore previous configs from any install: copy back from `~/.config/omarchy/backups/dotfiles-<timestamp>/`
