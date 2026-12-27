TERMUX_PKG_HOMEPAGE=https://pnpm.io
TERMUX_PKG_DESCRIPTION="Fast, disk space efficient package manager for JavaScript"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="12.31.0"
TERMUX_PKG_SRCURL="https://github.com/pnpm/pnpm/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=5b0163792888cbbb9540fce420214e2de4c2f0f7d0293718fa3ca2a356dd8de8
TERMUX_PKG_DEPENDS="git, nodejs | nodejs-lts"
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_UPDATE_VERSION_REGEXP="^v?[0-9]+\.[0-9]+\.[0-9]+$"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	# Install the workspace toolchain with the Android target before building.
	if [[ -f rust-toolchain.toml ]]; then
		TERMUX_RUST_VERSION=$(sed -n 's/^channel = "\([0-9.]*\)"$/\1/p' rust-toolchain.toml)
		export TERMUX_RUST_VERSION
		rm -f rust-toolchain.toml
	fi
	termux_setup_rust

	if [[ -f .cargo/config.toml ]]; then
		sed -i '/# >>> pnpm-managed cargo sources >>>/,/# <<< pnpm-managed cargo sources <<</d' .cargo/config.toml
	fi

	if [[ "$TERMUX_ARCH" == "i686" ]]; then
		local patch="$TERMUX_PKG_BUILDER_DIR/sha2-no-asm.diff"
		echo "Applying patch: $(basename "$patch")"
		patch -p1 < "$patch"
	fi
}

termux_step_make_install() {
	local CARGO_DEBUG_FLAG=''
	if [[ "$TERMUX_DEBUG_BUILD" == "true" ]]; then
		CARGO_DEBUG_FLAG='--debug'
	fi

	cargo install \
		--path pnpm/crates/cli \
		--bin pnpm \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--force \
		--locked \
		--no-track \
		--target "$CARGO_TARGET_NAME" \
		--root "$TERMUX_PREFIX" \
		$CARGO_DEBUG_FLAG
}

termux_step_post_make_install() {
	# cargo install also drops a .crates.toml/.crates2.json receipt in
	# $TERMUX_PREFIX - not wanted in the package.
	rm -f "${TERMUX_PREFIX}/.crates.toml" "${TERMUX_PREFIX}/.crates2.json"

	# Create symlink for pnpx pointing to pnpm
	ln -sf pnpm "${TERMUX_PREFIX}/bin/pnpx"
}
