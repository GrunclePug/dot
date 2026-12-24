#!/bin/sh
userresources=$HOME/.Xresources
usermodmap=$HOME/.Xmodmap
sysresources=/etc/X11/xinit/.Xresources
sysmodmap=/etc/X11/xinit/.Xmodmap

# merge in defaults and keymaps
if [ -f "$sysresources" ]; then
    xrdb -merge "$sysresources"
fi

if [ -f "$sysmodmap" ]; then
    xmodmap "$sysmodmap"
fi

if [ -f "$userresources" ]; then
    xrdb -merge "$userresources"
fi

if [ -f "$usermodmap" ]; then
    xmodmap "$usermodmap"
fi

# The active theme's colours for dwm, dmenu and st (~/.config/theme).
if [ -f "$HOME/.config/theme/Xresources" ]; then
    xrdb -merge "$HOME/.config/theme/Xresources"
fi

# start some nice programs from the xinitrc.d directory
if [ -d /etc/X11/xinit/xinitrc.d ] ; then
  for f in /etc/X11/xinit/xinitrc.d/?*.sh ; do
    [ -x "$f" ] && . "$f"
  done
  unset f
fi

# Qt apps take their colours from the GTK theme (gtk.css, so the active theme).
export QT_QPA_PLATFORMTHEME=gtk3

# Setup
picom -b &
feh --bg-fill -g +0-70 $HOME/Pictures/wallpaper.png &
slstatus &
nm-applet &
pa-applet &
dunst &
command -v battery_monitor >/dev/null && battery_monitor &  # laptops only (battery module)
command -v t3_pins >/dev/null && { pgrep -x t3_pins >/dev/null || t3_pins & }  # t3-pins module
exec dwm
#export XDG_SESSION_TYPE=x11
#export XDG_CURRENT_DESKTOP=dwm
#exec dbus-launch --exit-with-session dwm
