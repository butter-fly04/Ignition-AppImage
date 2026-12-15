#!/bin/sh

set -eu

ARCH=$(uname -m)
VERSION=$(cat ~/version)
export ARCH VERSION
export OUTPATH=./dist
export ADD_HOOKS="self-updater.hook"
export UPINFO="gh-releases-zsync|${GITHUB_REPOSITORY%/*}|${GITHUB_REPOSITORY#*/}|latest|*$ARCH.AppImage.zsync"
export ICON=/usr/share/icons/hicolor/scalable/apps/io.github.flattool.Ignition.svg
export DESKTOP=/usr/share/applications/io.github.flattool.Ignition.desktop
export DEPLOY_GTK=1
export GTK_DIR=gtk-4.0
export DEPLOY_LOCALE=1
export STARTUPWMCLASS=io.github.flattool.Ignition # Default to Wayland's wmclass. For X11, GTK_CLASS_FIX will force the wmclass to be the Wayland one.
export GTK_CLASS_FIX=1

# Deploy dependencies. Ignition is a GJS app, so its GTK/libadwaita
# dependencies are loaded through GObject-Introspection rather than ldd;
# add them explicitly so quick-sharun bundles their closures.
quick-sharun /usr/bin/gjs \
             /usr/bin/gio \
             /usr/bin/io.github.flattool.Ignition \
             /usr/share/ignition \
             /usr/lib/gjs \
             /usr/lib/libgtk-4.so* \
             /usr/lib/libadwaita-1.so* \
             /usr/lib/libgdk_pixbuf-2.0.so* \
             /usr/lib/libgirepository-*.so*

# Point the generated GJS launcher at the AppImage mount instead of /usr,
# and use the bundled gjs interpreter through PATH.
python3 ./patches/fix-launcher.py ./AppDir/bin/io.github.flattool.Ignition

# quick-sharun strips DBusActivatable from the desktop file; drop the matching
# D-Bus service file too, since its Exec path is not valid inside the AppImage.
rm -f ./AppDir/share/dbus-1/services/io.github.flattool.Ignition.service

# Sanity checks for the bundled runtime
test -x ./AppDir/bin/io.github.flattool.Ignition
test -x ./AppDir/bin/gjs
test -f ./AppDir/share/ignition/src/main.js
test -f ./AppDir/share/ignition/ui.gresource
test -f ./AppDir/share/ignition/icons.gresource
./AppDir/bin/gjs --version
./AppDir/bin/gio --version

# Turn AppDir into AppImage
quick-sharun --make-appimage

# Test the final app
quick-sharun --test ./dist/*.AppImage
