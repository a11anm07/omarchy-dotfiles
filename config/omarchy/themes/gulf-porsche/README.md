# Gulf Porsche for Omarchy

A theme built around the light `Gulf-07-Desktop-Light-4K.png` from your
Downloads folder, with dark slate app surfaces and soft cream text to
reduce brightness. Navy, orange, and sky-blue window borders echo its
three racing stripes. The status bar uses navy with cream text and
orange highlights.

Wallpaper samples: cream `#FCFAF0`, navy `#023075`, orange `#FE6D10`, and
sky blue `#76D3FD`. Applications use slate `#1C2531`, with dark-mode
terminal, editor, shell, browser chrome, and supported desktop app
settings. Terminal colors distinguish errors, success, paths, and other
semantic colors.

Omarchy generates the terminal, shell, editor, browser, btop, and other
supported application colors from `colors.toml`. The wallpaper is a copy
of your original 3840 × 2160 wallpaper; the Downloads file remains available.

## Apply

Copy this directory to `~/.config/omarchy/themes/gulf-porsche`, then run:

```bash
omarchy theme set gulf-porsche
```

To return to the theme active before this was installed:

```bash
omarchy theme set dos-moos
```

Edit `colors.toml` and reapply to adjust the palette. Bar and control
overrides are in `shell.bar.toml` and `shell.controls.toml`.
