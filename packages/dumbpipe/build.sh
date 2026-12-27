TERMUX_PKG_HOMEPAGE=https://www.dumbpipe.dev/
TERMUX_PKG_DESCRIPTION="A CLI tool to pipe data over the network, with NAT hole punching"
TERMUX_PKG_LICENSE="Apache-2.0, MIT"
TERMUX_PKG_LICENSE_FILE="
LICENSE-APACHE
LICENSE-MIT
"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.40.3"
TERMUX_PKG_SRCURL="https://github.com/n0-computer/dumbpipe/archive/refs/tags/v$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=baa87aaff7613602e7b6f8367d65880a551883b94d042ef37fddbcc325ae5876
TERMUX_PKG_DEPENDS="resolv-conf"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	export CARGO_PROFILE_RELEASE_PANIC=unwind
	termux_setup_rust

	cargo vendor
	find ./vendor \
		-mindepth 1 -maxdepth 1 -type d \
		! -wholename ./vendor/rustls-platform-verifier \
		! -wholename ./vendor/n0-dns-resolver \
		! -wholename ./vendor/netdev \
		-exec rm -rf '{}' \;

	find vendor/rustls-platform-verifier -type f -print0 | \
		xargs -0 sed -i \
		-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
		-e "s|ANDROID|DISABLING_THIS_BECAUSE_IT_IS_FOR_BUILDING_AN_APK|g" \
		-e 's|"linux"|"android"|g'

	# Standalone CLI processes have no Android activity to supply a JNI context.
	patch -p1 -d vendor/n0-dns-resolver < "$TERMUX_PKG_BUILDER_DIR/n0-dns-resolver.diff"
	sed -i "s|/etc/|$TERMUX_PREFIX/etc/|g" \
		vendor/n0-dns-resolver/src/system_config/{unix,hosts}.rs \
		vendor/netdev/src/os/unix/dns.rs

	cat >> Cargo.toml <<-EOF

		[patch.crates-io]
		rustls-platform-verifier = { path = "./vendor/rustls-platform-verifier" }
		n0-dns-resolver = { path = "./vendor/n0-dns-resolver" }
		netdev = { path = "./vendor/netdev" }
	EOF
}
