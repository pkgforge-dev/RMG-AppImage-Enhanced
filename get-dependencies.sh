#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	base-devel        \
	cmake             \
	freetype2         \
	git               \
	hidapi            \
	libsamplerate     \
	libusb            \
	minizip           \
	nasm              \
	ninja             \
	qt6-base          \
	qt6-svg           \
	qt6-websockets    \
	sdl3              \
	sdl3_net          \
	speexdsp          \
	vulkan-headers    \
	zlib              \
	zstd

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common

echo "Building RMG..."
echo "---------------------------------------------------------------"
git clone https://github.com/Rosalie241/RMG.git ./rmg
cd ./rmg

# Determine to build nightly or stable
if [ "${DEVEL_RELEASE-}" = 1 ]; then
	git rev-parse --short HEAD > ~/version
else
	git fetch --tags origin
	TAG=$(git tag --sort=-v:refname | grep -vi 'rc\|alpha\|beta' | head -1)
	git checkout "$TAG"
	echo "${TAG#v}" > ~/version
fi

# Make installed paths relative to the executable so the app is relocatable
git apply ../patches/rmg-relocatable.patch

case "$ARCH" in
	x86_64)  CFLAGS="-march=x86-64-v3 -O3" ;;
	aarch64) CFLAGS="-O3" ;;
	*)       >&2 echo "ERROR: Unknown arch: $ARCH"; exit 1 ;;
esac

mkdir -p ./build
cd ./build
cmake .. \
	-G Ninja                     \
	-DCMAKE_BUILD_TYPE=Release   \
	-DCMAKE_INSTALL_PREFIX=/usr  \
	-DCMAKE_INSTALL_LIBDIR=lib   \
	-DPORTABLE_INSTALL=OFF       \
	-DCMAKE_C_FLAGS="$CFLAGS"    \
	-DCMAKE_CXX_FLAGS="$CFLAGS"
cmake --build . --parallel "$(nproc)"
cmake --install . --strip
