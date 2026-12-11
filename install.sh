#!/bin/bash
# Installs the Neon HUD shell plugin and its companion theme into an existing
# Omarchy installation. Nothing is applied here: enabling neon mode is a
# separate, explicit step (it touches the login screen and the bootloader).
set -euo pipefail

REPO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
PLUGIN_ID=sri.hud
THEME_SLUG=neon-hud
PLUGIN_DST="$HOME/.config/omarchy/plugins/$PLUGIN_ID"
THEME_DST="$HOME/.config/omarchy/themes/$THEME_SLUG"

say() { printf '%s\n' "$*"; }
die() { printf 'install: %s\n' "$*" >&2; exit 1; }

[[ -d $OMARCHY_PATH ]] || die "Omarchy not found at $OMARCHY_PATH"
[[ -f $REPO_DIR/plugin/manifest.json ]] || die "run this from the repository root"

for tool in jq magick; do
  command -v "$tool" >/dev/null 2>&1 || die "$tool is required (neon mode uses it)"
done

# Replace only directories that are recognisably ours, so a typo cannot wipe an
# unrelated plugin or theme that happens to share the name.
if [[ -d $PLUGIN_DST && ! -f $PLUGIN_DST/manifest.json ]]; then
  die "$PLUGIN_DST exists and is not a plugin; refusing to replace it"
fi
if [[ -d $THEME_DST && ! -f $THEME_DST/colors.toml ]]; then
  die "$THEME_DST exists and is not a theme; refusing to replace it"
fi

mkdir -p "$(dirname "$PLUGIN_DST")" "$(dirname "$THEME_DST")"
rm -rf "$PLUGIN_DST" "$THEME_DST"
cp -a "$REPO_DIR/plugin" "$PLUGIN_DST"
cp -a "$REPO_DIR/theme" "$THEME_DST"

chmod +x "$PLUGIN_DST"/hud-telemetry "$PLUGIN_DST"/neon-mode "$PLUGIN_DST"/neon-root

say "Installed:"
say "  plugin  $PLUGIN_DST"
say "  theme   $THEME_DST"
say ""
say "Next:"
say "  1. place the widget in the bar:"
say "       omarchy plugin enable $PLUGIN_ID left"
say "       omarchy-shell shell rescanPlugins"
say "  2. turn neon mode on (one password / fingerprint prompt):"
say "       $PLUGIN_DST/neon-mode on"
say ""
say "Turn it off again at any time with:  $PLUGIN_DST/neon-mode off"
