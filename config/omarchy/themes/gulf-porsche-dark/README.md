# Gulf Porsche Dark for Omarchy

A separate dark companion to Gulf Porsche, built around
`Gulf-07-Desktop-Dark-4K.png` from your Downloads folder.

Charcoal surfaces and cream lettering match the wallpaper. Orange and
sky-blue accents carry its racing stripes into window borders, shell
controls, terminals, and supported applications. The status bar uses the
navy stripe, cream text, and orange highlights.

Sampled palette: charcoal `#131314`, cream `#FAFAF1`, orange `#FD6F13`,
sky blue `#61CBFC`, and navy `#022F72`. Semantic terminal colors are
chosen for readability on the charcoal background.

Omarchy generates the app configurations from `colors.toml`. The wallpaper
in `backgrounds/` is an unchanged copy of the 3840 × 2160 Downloads image.

## Apply

Copy this directory to `~/.config/omarchy/themes/gulf-porsche-dark`, then:

```bash
omarchy theme set gulf-porsche-dark
```

Switch back to the light Gulf theme:

```bash
omarchy theme set gulf-porsche
```

Edit `colors.toml` and reapply to adjust the palette. Bar and control
overrides are in `shell.bar.toml` and `shell.controls.toml`.
