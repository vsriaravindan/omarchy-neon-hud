# Neon HUD (`sri.hud`)

A core-telemetry bar widget for the Omarchy shell with a keyboard-driven HUD
console, plus **Neon mode**: one switch that takes the whole machine from the
Limine bootloader and login screen down to the file manager into the neon
aesthetic — and puts every one of those back exactly as it was.

## In the bar

| Where | What |
|---|---|
| Glyph | Microchip, theme-accent tinted while neon mode is on |
| Label | Package temperature in °C |
| Left click | Open/close the HUD console |
| Right click | Rescan telemetry immediately |

When neon mode is off the widget stays in the bar as a dim, label-less control
with the tooltip *"Neon mode off — click to restore"*, so there is always a way
back from the UI.

## The console

- Cyan→magenta gauge for CPU busy percentage, tick rail and arc head.
- Temp / Memory / Storage meters with neon fill bars.
- Load trace: the last 45 CPU samples (90 s at the 2 s poll).
- Telemetry rows: uptime, kernel, memory used/total, storage used/total.
- **Neon mode switch** with an honest state line: *On — boot, login, desktop and
  apps*, *On — desktop only; boot/login need a password*, or *Off — everything
  back to stock*.
- Scan grid, corner brackets, live LED and a slow scan sweep (the sweep follows
  `omarchy toggle animations`).
- `R` rescans, `Esc` closes.

## Neon mode

```bash
neon-mode on            # desktop + login + bootloader
neon-mode off           # restore everything
neon-mode status        # JSON: enabled / theme / boot / plymouth
neon-mode toggle
neon-mode on --user-only   # desktop only (no password)
neon-mode off --user-only
```

Or from the shell:

```bash
omarchy-shell sri.hud setMode on
omarchy-shell sri.hud mode        # cached state JSON
```

### What it changes

| Layer | Change | Undo |
|---|---|---|
| Shell + terminal + btop etc. | `omarchy theme set neon-hud` | previous theme name from the snapshot |
| GTK apps, incl. the file manager | full HUD skin: `gtk/gtk.css` + textures, square geometry, scanline/grid backdrop, corner brackets, small-caps monospace labels, cyan selection glow; `Adwaita-dark`; icon theme `Neon-HUD` (cyan folders derived from Yaru-dark) | CSS/textures removed, previous CSS restored, previous gsettings values |
| Login (SDDM) | own `neon-hud` greeter: grid backdrop, HUD frame, clock, wordmark, cyan field; selected by `/etc/sddm.conf.d/zz-neon-hud.conf` | drop-in and theme directory removed |
| Boot splash (Plymouth) | own `neon-hud` theme: grid backdrop, wordmark, `INITIALIZING` readout, recoloured passphrase dialog; UKI rebuilt with `limine-mkinitcpio` | `plymouthd.conf` restored, theme removed, UKI rebuilt |
| Bootloader (Limine) | `/boot/limine.conf` palette + branding + wallpaper on the ESP, help text hidden, translucent panel | `/var/lib/neon-hud/limine.conf.bak`, wallpaper removed |

### The file manager skin

`gtk/` in this plugin holds the GTK4 HUD skin installed as
`~/.config/gtk-4.0/` while neon mode is on:

- `gtk.css` — layout-neutral restyle: no borders or padding on app-owned
  widgets (that makes Nautilus overflow long file names), only colour,
  `box-shadow`, background texture and type.
- `hud-texture.png` — 48 px scanline + grid tile painted on windows and views.
- `hud-corner-*.png` — the four cyan corner brackets on the file views.

The result: angular instrument framing, `HOME`-style small-caps monospace
chrome, uppercase file labels, cyan glowing selection and scrollbars. The
`Neon-HUD` icon theme supplies the cyan folders, derived from Yaru-dark by hue
rotation.

### What `off` removes

A full `off` is a reset, not just a theme swap. It:

1. restores the previous theme (and therefore wallpaper, shell, terminal colours),
2. deletes the GTK HUD skin (`gtk.css`, textures, corner marks) and restores
   any `gtk.css` that existed before,
3. puts back the previous GTK theme, colour scheme and icon theme, and removes
   the `Neon-HUD` icon theme from `~/.local/share/icons`,
4. restores the packaged Plymouth splash and SDDM greeter from
   `/var/lib/neon-hud/`,
5. restores the original `/boot/limine.conf`,
6. quits Nautilus so the next window is truly stock (GTK cannot restyle a
   running process), and
7. deletes the snapshot in `~/.local/state/sri.hud/`.

The one deliberate exception is the bar chip: it stays as a dim, label-less
control so neon mode can be switched back on from the UI.

### Privileges

Only the login and bootloader rows need root, and they run as **one** root
transaction (`neon-root`) behind a single password dialog
(`~/.local/bin/sudo-dsh`). That transaction also rebuilds the unified kernel
image, because the Plymouth theme lives inside the initramfs. Type the password — or, because this machine's sudo
PAM stack tries the fingerprint reader first, just touch the sensor — then hit
OK.

Dismissing the dialog never leaves a half-themed boot: the desktop still
toggles, the state reports *desktop only*, and running `on` again (or flipping
the switch) finishes the job. `off` prompts only when something privileged was
actually applied.

### Snapshot

- `~/.local/state/sri.hud/mode.json` — previous theme, GTK and icon settings,
  copied CSS files, Plymouth theme, per-layer state. Deleted when a full `off`
  succeeds.
- `/var/lib/neon-hud/` — root-owned originals of every SDDM/Plymouth file and
  `limine.conf.bak`. Kept as the safety net.

## Data

`hud-telemetry` prints one JSON line per call:

```json
{"cpu":12,"temp":50,"mem":35,"memUsed":5.5,"memTotal":15.4,
 "disk":52,"diskUsed":25,"diskTotal":49,"uptime":4102,
 "kernel":"7.2.15-1-omarchy"}
```

CPU from `/proc/stat` deltas (state in `$XDG_RUNTIME_DIR/sri.hud/`),
temperature from `coretemp`/`k10temp`/`zenpower` with an `x86_pkg_temp`
fallback, memory from `/proc/meminfo`, storage from `df -kP /`. Every value is
normalised to a number; the panel clamps it again and renders plain text only.

## IPC

```bash
omarchy-shell sri.hud status      # telemetry JSON
omarchy-shell sri.hud refresh     # force a rescan
omarchy-shell sri.hud mode        # neon mode state
omarchy-shell sri.hud setMode on  # or off
omarchy-shell sri.hud open | close | toggle
```

## Files

```
manifest.json     plugin manifest (bar-widget, entry Panel.qml)
Panel.qml         bar button + KeyboardPanel console + mode switch + IPC
Gauge.qml         radial CPU gauge (Canvas)
Sparkline.qml     load trace (Canvas)
StatBar.qml       labelled meter with neon fill
HudRow.qml        telemetry line
HudBackdrop.qml   scan grid + corner brackets (Canvas)
hud-telemetry     JSON collector
neon-mode         whole-stack on/off engine (user level)
neon-root         single privileged transaction (login + bootloader)
sddm/             neon SDDM greeter (QML + assets)
plymouth/         neon Plymouth theme (script + assets)
i18n/en.json      strings
```

## Companion theme

`~/.config/omarchy/themes/neon-hud/` holds the palette (`colors.toml`), shell
surfaces (`shell.toml`), `icons.theme` (Neon-HUD), the boot/login wordmark
(`unlock.png`), a generated neon-grid wallpaper and a preview.
