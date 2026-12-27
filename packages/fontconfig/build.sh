TERMUX_PKG_HOMEPAGE=https://www.freedesktop.org/wiki/Software/fontconfig/
TERMUX_PKG_DESCRIPTION="Library for configuring and customizing font access"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.18.4"
# Use the release tarball with a published checksum. GitLab's generated archives can vary.
TERMUX_PKG_SRCURL=https://gitlab.freedesktop.org/api/v4/projects/890/packages/generic/fontconfig/$TERMUX_PKG_VERSION/fontconfig-$TERMUX_PKG_VERSION.tar.xz
TERMUX_PKG_SHA256=95013637eff5f81d4871dd16cd098c273264c16d0f9f0b27cc43b81b2794bee3
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="freetype, libexpat, ttf-dejavu"
TERMUX_PKG_BREAKS="fontconfig-dev"
TERMUX_PKG_REPLACES="fontconfig-dev"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--enable-libxml2=no
--enable-iconv=no
--disable-docs
--with-default-fonts=/system/fonts
--with-add-fonts=$TERMUX_PREFIX/share/fonts
"

termux_pkg_auto_update() {
	local latest_tag
	latest_tag="$(
		TERMUX_PKG_SRCURL=https://gitlab.freedesktop.org/fontconfig/fontconfig \
		termux_gitlab_api_get_tag
	)" || return 1
	termux_pkg_upgrade_version "$latest_tag"
}

termux_step_pre_configure() {
	export ac_cv_va_copy=C99
}
