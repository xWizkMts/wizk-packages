TERMUX_PKG_HOMEPAGE=https://x.ai/cli
TERMUX_PKG_DESCRIPTION="SpaceXAI's terminal-based AI coding agent"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="WizkTerm"
TERMUX_PKG_VERSION=1.0.45
TERMUX_PKG_REVISION=0
TERMUX_PKG_SRCURL="https://github.com/xai-org/grok-build/archive/2bdd1d6a6369de0e8c68132ea4539e9abd9e14a8.tar.gz"
TERMUX_PKG_SHA256=5c536ade62ca11f7ef3f5ef4f113799e8b1fa63a3df9efbc9dad1c5f0404584d
TERMUX_PKG_DEPENDS="bash, git, libc++, ripgrep"
TERMUX_PKG_BUILD_DEPENDS="cmake, ninja, libprotobuf"
TERMUX_PKG_RECOMMENDS="fd"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_NO_STATICSPLIT=true

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_protobuf

	export PROTOC="$(command -v protoc)"

	# Toolchain upstream pin là 1.94.0; repo hiện có 1.98.x nên bỏ pin.
	rm -f rust-toolchain.toml rust-toolchain

	: "${CARGO_HOME:=$HOME/.cargo}"
	export CARGO_HOME

	# Xoá target-specific rustflags trong .cargo/config.toml vì chúng pin
	# CPU/triple của Linux desktop, không hợp cho Android target.
	if [ -f .cargo/config.toml ]; then
		rm -f .cargo/config.toml
	fi

	# jemalloc trên Android gặp lỗi linker (thiếu __cxa_atexit stub riêng);
	# tắt feature jemalloc để dùng system allocator.
	export CARGO_FEATURES="--no-default-features --features stock,sandbox-enforce"

	# aws-lc-sys cần biết vị trí NDK.
	export ANDROID_NDK_ROOT="$NDK"
	export ANDROID_NDK="$NDK"
}

termux_step_make() {
	termux_setup_rust

	local _release_opt="--release"
	if [ "$TERMUX_DEBUG_BUILD" = "true" ]; then
		_release_opt=""
	fi

	# Cung cấp ripgrep binary host cho build.rs bundle (chỉ release).
	# build.rs tải binary musl cho linux-aarch64; Android target không có
	# asset nên phải override bằng path. Dùng ripgrep đã cài trong prefix.
	local _rg_path=""
	if [ "$TERMUX_DEBUG_BUILD" != "true" ]; then
		_rg_path="$(command -v rg || true)"
		if [ -n "$_rg_path" ]; then
			export GROK_TOOLS_BUNDLE_RG_PATH="$_rg_path"
		fi
	fi

	cargo build \
		-p xai-grok-pager-bin \
		--bin xai-grok-pager \
		$CARGO_FEATURES \
		$_release_opt \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME"
}

termux_step_make_install() {
	local _folder="release"
	if [ "$TERMUX_DEBUG_BUILD" = "true" ]; then
		_folder="debug"
	fi

	install -Dm700 \
		"target/${CARGO_TARGET_NAME}/${_folder}/xai-grok-pager" \
		"$TERMUX_PREFIX/bin/grok"

	# LICENSE và ghi chú bên thứ ba
	mkdir -p "$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME"
	install -Dm600 LICENSE "$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME/"
	install -Dm600 THIRD-PARTY-NOTICES "$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME/"
}
