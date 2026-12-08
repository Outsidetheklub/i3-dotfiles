#!/bin/sh
# i3 startup — 2026-09-22 (rebuilt from zero, trimmed to the essentials)
# Wallpaper + polkit + gamepad guard.
# Mouse accel is handled system-wide (/etc/X11/xorg.conf.d/99-mouse-noaccel.conf
# + mouse-watch.sh). Quickshell was removed from the i3 setup on 2026-09-22.

# Wait for X to settle
sleep 1

# X resources: Xcursor.theme/size live here. libXcursor reads these for X11 apps
# (rofi, kitty's window chrome, anything not going through GTK), and ~/.xprofile is
# NOT sourced on this box (LightDM Exec=i3). Without this, the cursor falls back to
# the 24px default and looks tiny next to the GTK setting.
[ -f "$HOME/.Xresources" ] && xrdb -merge "$HOME/.Xresources" 2>/dev/null

# Machine-specific values (untracked, optional): see examples/machine.env.
# Sourced before anything below, so display.sh and the scripts can use it.
[ -f "$HOME/.config/i3/machine.env" ] && . "$HOME/.config/i3/machine.env"

# Machine-specific display setup lives OUTSIDE this repo (so the same files work
# on every machine): ~/.config/i3/display.sh — copy examples/display.sh and edit.
# It's optional: nothing happens if the file isn't there.
#
# i3 does NOT enable outputs by itself, so on a multi-monitor machine this file
# is what turns the second screen on.
if [ -x "$HOME/.config/i3/display.sh" ]; then
    "$HOME/.config/i3/display.sh"
fi

# Secret service: Ente Auth (and any libsecret app) needs org.freedesktop.secrets.
# Fedora's minimal install has no gnome-keyring daemon, so libsecret fails with
# "Failed to unlock the keyring" and the app shows an empty window (2026-11-30).
# NOTE: the keyring is unlocked with its own password unless gnome-keyring-pam is
# installed and PAM is wired for lightdm - otherwise expect one prompt per login.
if command -v gnome-keyring-daemon >/dev/null 2>&1; then
    eval "$(gnome-keyring-daemon --start --components=secrets 2>/dev/null)" >/dev/null 2>&1 || true
fi

# Keyboard: Swedish layout for the ANSI board. seinans = stock `se` plus < > | on the
# 3rd level (Caps = that level), so an ANSI keyboard keeps them reachable. The variant
# is stowed at ~/.config/xkb/symbols/seinans.
# NOTE (Fedora 2026-11-30): LightDM's i3.desktop runs `Exec=i3` directly, so no Xsession
# script runs and ~/.xprofile is NEVER sourced on this box. This is the earliest hook we own.
# The -print | xkbcomp pipeline is what lets a per-user symbol file work: setxkbmap alone
# can't load a layout that isn't in /usr/share/X11/xkb.
if ! setxkbmap -I"$HOME/.config/xkb" -layout seinans -model pc105 \
        -option lv3:caps_switch -option terminate:ctrl_alt_bksp -print 2>/dev/null \
     | xkbcomp -I"$HOME/.config/xkb" -xkb - "$DISPLAY" 2>/dev/null; then
    setxkbmap se -option terminate:ctrl_alt_bksp 2>/dev/null
fi

# Night light — only when this machine has a location configured. Unset means we
# simply don't start it (no wrong-location tint for anyone else's clone).
#
# The tint is owned by night-light (local-bin/), NOT by a redshift daemon.
# Reasons, all measured on this box 2026-12-08:
#   * the NVIDIA driver COMPOUNDS successive gamma writes instead of replacing
#     them: Brightness 1.0 -> 0.72 -> 0.52 for the same 3000 K, and after a few
#     i3 restarts Gamma -0.37:1.0:2.9 / Brightness 0.39 = "colour blind";
#   * a redshift daemon re-applies on its own schedule, so it cannot hold a value;
#   * redshift ignores SIGTERM here, so orphans survive and fight over the ramp.
# night-light zeroes the ramps and applies one-shot once a minute (deterministic),
# and is a flock singleton, so running this file twice is harmless.
if [ -n "${REDSHIFT_LOCATION:-}" ]; then
    export REDSHIFT_LOCATION REDSHIFT_NIGHT_TEMP REDSHIFT_DAY_TEMP 2>/dev/null || true
    pkill -x redshift 2>/dev/null || true
    sleep 0.2
    pkill -9 -x redshift 2>/dev/null || true
    night-light >> /tmp/night-light.log 2>&1 &
fi

# Background: none — solid black. i3/X have no wallpaper of their own; the root
# window is black unless something paints it. To go back to an image later,
# uncomment the feh line (image must exist) —
# feh --bg-fill "$HOME/Pictures/Wallpapers/52HVcjStCQTsaDJWzEt946.jpg"
xsetroot -solid "#000000"
# Kill LightDM's leftover wallpaper. The greeter paints Debian's login
# background into a 1920x1080 root pixmap and leaves _XROOTPMAP_ID /
# ESETROOT_PMAP_ID pointing at it; those properties outlive the greeter.
# xsetroot only sets the background pixel, so with nothing else done picom
# paints the root from the stale pixmap — the Debian 13 wallpaper appeared on
# empty workspaces the moment VSync was switched on (2026-11-04). Clearing the
# properties makes picom fall back to the black pixel set above.
xprop -root -remove _XROOTPMAP_ID -remove ESETROOT_PMAP_ID 2>/dev/null || true

# Polkit auth agent (so Thunar can ask for a password to mount drives etc).
# The wrapper finds whichever agent package is installed and no-ops if none is;
# it is duplicate-guarded itself.
~/.local/bin/polkit-agent &

# SPICE guest agent — VMs only: clipboard sharing with the host, plus automatic
# resolution resize. i3 does NOT run XDG autostart entries, so the .desktop file
# spice-vdagent ships never fires and the clipboard silently does nothing — start
# it here instead. The virtio-port check makes this a no-op on bare metal.
if [ -e /dev/virtio-ports/com.redhat.spice.0 ] && command -v spice-vdagent >/dev/null 2>&1; then
    pgrep -x spice-vdagent >/dev/null 2>&1 || spice-vdagent &
fi

# Compositor — VSync only, no effects (see ~/.config/picom/picom.conf).
# i3 has no compositor of its own, so without this, X11 windowed content tears.
# Opt-in per machine: set PICOM_VSYNC=1 in machine.env — the desktop is tear-free
# and opts out. Guarded so reloading i3 doesn't stack compositors.
if [ "${PICOM_VSYNC:-0}" = 1 ]; then
    pgrep -x picom >/dev/null 2>&1 || picom &
fi

# Screenshots need no daemon any more: maim + slop + xclip, via
# ~/.local/bin/screenshot.sh (bound to Print / $mod+Shift+s in the i3 config).
# flameshot's login-time retry loop is gone with it — see 2026-09-26.

# Gamepad idle guard — DPMS can't see controller input, so it would blank the
# screen mid-game ("AFK"). Disables blanking while the gamepad is in use and
# restores it afterwards. (singleton via flock)
~/.local/bin/gamepad-idle-guard >> /tmp/gamepad-idle-guard.log 2>&1 &

# Media idle guard — the idle timer only counts INPUT, so a playing video still
# blanked the screen after 10 min (Vasileios, 2026-12-08). Resets the X idle
# counter while audio (PipeWire) or MPRIS media is playing, and leaves normal
# blanking alone otherwise. The bar shows MEDIA while it is holding.
~/.local/bin/media-idle-guard >> /tmp/media-idle-guard.log 2>&1 &
