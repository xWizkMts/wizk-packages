TERMUX_PKG_HOMEPAGE=https://bitbucket.org/mpyne/game-music-emu/wiki/Home
TERMUX_PKG_DESCRIPTION="A collection of video game music file emulators"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.6.6"
TERMUX_PKG_SRCURL=https://github.com/libgme/game-music-emu/releases/download/${TERMUX_PKG_VERSION}/libgme-${TERMUX_PKG_VERSION}-src.tar.gz
TERMUX_PKG_SHA256=e24407e28b0f9cff49fe725c9b5f71c0d6afd85176e907a3413188dc8dc142b7
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libc++, zlib"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DGME_YM2612_EMU=Nuked
-DENABLE_UBSAN=OFF
"
