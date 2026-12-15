#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	base-devel         \
	blueprint-compiler \
	dconf              \
	desktop-file-utils \
	gettext            \
	git                \
	gjs                \
	glib2              \
	gtk4               \
	hicolor-icon-theme \
	libadwaita         \
	meson              \
	ninja              \
	pkgconf            \
	python             \
	typescript

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano

echo "Building Ignition from source..."
echo "---------------------------------------------------------------"
git clone --recursive https://github.com/flattool/ignition ./Ignition
(
	cd ./Ignition

	git fetch --tags origin
	TAG=$(git tag --sort=-v:refname | grep -viE 'rc|alpha|beta|pre' | head -1)
	git checkout "$TAG"
	git submodule update --init --recursive
	echo "${TAG#v}" > ~/version

	meson setup build --prefix=/usr --buildtype=release
	meson compile -C build
	meson install -C build
)
