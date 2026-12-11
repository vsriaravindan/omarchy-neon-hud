# Neon HUD for Omarchy

A neon instrument-panel bar widget for the [Omarchy](https://omarchy.org) shell —
plus **one switch that themes the whole machine**: Limine bootloader, Plymouth
boot splash, SDDM login, desktop, GTK apps and the file manager. Flip it off and
every one of those goes back to how it was.

![Neon HUD panel](docs/panel.png)

![Themed file manager](docs/file-manager.png)

## What you get

- **Bar widget** — package temperature next to a microchip glyph, live from
  `/proc` and the `coretemp` hwmon.
- **HUD console** — cyan→magenta CPU gauge, temperature/memory/storage meters, a
  45-sample load trace, uptime/kernel/memory rows, scan grid, corner brackets and
  a live LED. `R` rescans, `Esc` closes.
- **Neon mode** — a switch in the panel that applies, in one action:
  - the `neon-hud` Omarchy theme (shell, wallpaper, terminal, btop, Hyprland borders),
  - a GTK4 HUD skin for apps and the file manager (square chrome, scanline/grid
    texture, corner brackets, small-caps monospace labels, cyan selection glow),
  - a `Neon-HUD` icon theme with cyan folders,
  - Plymouth splash + SDDM login restaged with the neon palette and wordmark,
  - the Limine bootloader palette and branding.
- **A real undo** — `off` restores the previous theme, GTK/icon settings, GTK
  CSS, the packaged Plymouth/SDDM greeter and the original `limine.conf`, then
  deletes its own snapshot.

## Requirements

- Omarchy 4.x (developed on 4.5.0-3), Arch Linux, Hyprland
- `jq` and ImageMagick (`magick`) — both ship with Omarchy
- The `Yaru-dark` icon theme (ships with Omarchy) — the cyan folders are derived
  from it locally at install time
- `sudo` for the login/bootloader half (password or fingerprint, once per toggle)

## Install

```bash
git clone https://github.com/vsriaravindan/omarchy-neon-hud.git
cd omarchy-neon-hud
./install.sh
```

The installer only copies files into `~/.config/omarchy/plugins/sri.hud` and
`~/.config/omarchy/themes/neon-hud`; it applies nothing.

Then place the widget and load it:

```bash
omarchy plugin enable sri.hud left     # or: right / centerEnd / ...
omarchy-shell shell rescanPlugins
```

Finally switch the whole stack on (one auth prompt):

```bash
~/.config/omarchy/plugins/sri.hud/neon-mode on
```

Or click the chip in the bar → **Neon mode** → toggle.

## Using it

| Action | Result |
|---|---|
| Click the chip | Open/close the HUD console |
| Right-click the chip | Rescan telemetry |
| `R` in the console | Rescan |
| `Esc` | Close the console |
| Console → Neon mode switch | Apply/undo the whole stack |

CLI:

```bash
neon-mode on              # desktop + login + bootloader (one auth prompt)
neon-mode off             # restore everything
neon-mode status          # JSON: enabled / theme / boot / plymouth
neon-mode toggle
neon-mode on --user-only  # desktop only, no privilege needed
neon-mode off --user-only
```

Shell IPC:

```bash
omarchy-shell sri.hud status        # telemetry JSON
omarchy-shell sri.hud refresh
omarchy-shell sri.hud mode          # {"enabled":true,"busy":false}
omarchy-shell sri.hud setMode on    # or off
omarchy-shell sri.hud open | close | toggle
```

## How it works

```
plugin/
  manifest.json     bar-widget manifest (entry point: Panel.qml)
  Panel.qml         bar button + KeyboardPanel console + mode switch + IPC
  Gauge.qml         radial CPU gauge (Canvas)
  Sparkline.qml     load trace (Canvas)
  StatBar.qml       labelled meter
  HudRow.qml        telemetry row
  HudBackdrop.qml   scan grid + corner brackets (Canvas)
  hud-telemetry     JSON collector (2 s poll)
  neon-mode         whole-stack engine, user level
  neon-root         the single privileged transaction
  gtk/              GTK4 HUD stylesheet + texture + corner marks
  i18n/en.json      strings
theme/
  colors.toml       neon palette
  shell.toml        shell surfaces (bar, popups, menu, notifications, lock…)
  icons.theme       Neon-HUD
  unlock.png        boot/login wordmark
  backgrounds/      generated neon-grid wallpaper
  preview.png
```

**Telemetry.** `hud-telemetry` reads `/proc/stat` (CPU busy from deltas, state in
`$XDG_RUNTIME_DIR`), `coretemp`/`k10temp` hwmon with an `x86_pkg_temp` fallback,
`/proc/meminfo` and `df -kP /`. It prints one JSON line; the panel clamps every
field again and renders plain text only.

**The mode engine.** `neon-mode on` takes a snapshot first
(`~/.local/state/sri.hud/mode.json`: previous theme, GTK theme, icon theme,
colour scheme, whether `gtk.css` existed, Plymouth theme), then applies the user
layer. The privileged half is a single `neon-root apply` run as root through
`sudo-dsh`.

**The privileged transaction.** `neon-root` restages the packaged Plymouth and
SDDM themes with the neon palette and logo — the same files and `sed`/recolour
steps Omarchy's own publisher uses — and rewrites the colour/branding keys of
`/boot/limine.conf`, leaving boot entries untouched. Before touching anything it
copies the originals to `/var/lib/neon-hud/`.

**Turning it off.** `neon-mode off` restores the snapshot (theme first, then the
GTK/icon settings so the theme's own `icons.theme` cannot win), removes the HUD
stylesheet, texture, corner marks and the `Neon-HUD` icon directory, restores the
root backups, and quits Nautilus so the next window is stock. The snapshot is
deleted only after a fully successful revert; if the auth prompt was dismissed,
the desktop still reverts and the state honestly reports that boot/login are
still neon.

**The GTK skin** is deliberately layout-neutral: colour, `box-shadow`,
`background-image` and type only. No borders, padding or margins on app-owned
widgets, because that makes Nautilus overflow long file names. Chrome comes from
a scanline/grid texture tile, four corner-bracket PNGs positioned on the view,
`border-radius: 0` throughout, and small-caps monospace labels.

**Icons.** The repository ships no third-party artwork: `install_icons` renders
`Neon-HUD` from the locally installed `Yaru-dark` by hue-rotating only the
folder/home/places icons (ImageMagick `-modulate 100,112,190`).

**Wallpaper.** `tools/gen-wallpaper.py` emits the SVG that produced
`theme/backgrounds/1-neon-grid.png`; rasterise with `rsvg-convert`.

## Turning everything off

```bash
~/.config/omarchy/plugins/sri.hud/neon-mode off
```

That restores, in order: theme and wallpaper, GTK theme/icon theme/colour
scheme, GTK CSS and textures, the `Neon-HUD` icon directory, Plymouth + SDDM,
and `limine.conf`. Nautilus is quit so it reopens stock.

Notes:

- The login screen and bootloader only *look* different after the next logout or
  reboot — they are files on disk, not a live process.
- Toggling quits the running Nautilus (GTK cannot restyle a live process).
- The bar chip stays as a dim, label-less control so the mode can be switched
  back on.
- `omarchy update` can regenerate the packaged Plymouth/SDDM files; run
  `neon-mode on` again afterwards to republish them.

## Uninstall

```bash
~/.config/omarchy/plugins/sri.hud/neon-mode off
omarchy plugin disable sri.hud
rm -rf ~/.config/omarchy/plugins/sri.hud ~/.config/omarchy/themes/neon-hud
```

`/var/lib/neon-hud/` holds the original login/boot files; it is only read by the
revert path and can be removed once neon mode is off for good.

## Status

Built and tested against Omarchy 4.5.0-3 on an Acer Aspire A715-75G
(Intel + NVIDIA, 1920×1080, Wayland). The theme is tuned for that machine;
everything is plain TOML/JSON/QML and easy to adjust.
