#!/usr/bin/env bash
# Install everything the build needs inside this repository. No root access.
# It is safe to run again: a finished step is skipped or only updated.
set -euo pipefail
cd "$(dirname "$0")/.."

SDK_DIR=.zephyr-sdk
SDK_TOOLCHAINS=(arm-zephyr-eabi xtensa-espressif_esp32s3_zephyr-elf)
# Closed-source radio files: ESP32-S3, and the CYW43439 of the Pico 2 W.
BLOBS='lib/esp32s3/|.*COMPONENT_43439/'

step() { printf '\033[34m>> %s\033[0m\n' "$*"; }
die() { printf '\033[31mError: %s\033[0m\n' "$*" >&2; exit 1; }

check_host() {
	[ "$(uname -sm)" = "Linux x86_64" ] || die "this script supports only Linux x86_64"
	local tool
	for tool in git python3 cmake gcc curl wget tar xz sha256sum; do
		command -v "$tool" >/dev/null || die "'$tool' is not installed"
	done
	python3 -c 'import sys; sys.exit(sys.version_info < (3, 12))' ||
		die "Python 3.12 or later is necessary"
}

# The SDK holds the compilers. Zephyr says which version it needs.
install_sdk() {
	local version name url tmp toolchain
	version=$(<zephyr/SDK_VERSION)
	if [ "$(cat $SDK_DIR/sdk_version 2>/dev/null)" != "$version" ]; then
		name=zephyr-sdk-${version}_linux-x86_64_minimal.tar.xz
		url=https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v$version
		tmp=$(mktemp -d .zephyr-sdk-tmp.XXXXXX)
		curl -fsSL --retry 3 -o "$tmp/$name" "$url/$name"
		curl -fsSL --retry 3 "$url/sha256.sum" | grep " $name\$" >"$tmp/sum"
		(cd "$tmp" && sha256sum --check --quiet sum)
		tar -xJf "$tmp/$name" -C "$tmp"
		rm -rf "$SDK_DIR"
		mv "$tmp/zephyr-sdk-$version" "$SDK_DIR"
		rm -rf "$tmp"
	fi
	# Without -c, the SDK writes nothing outside this directory.
	for toolchain in "${SDK_TOOLCHAINS[@]}"; do
		$SDK_DIR/setup.sh -t "$toolchain"
	done
	[ -d $SDK_DIR/hosttools/sysroots ] || $SDK_DIR/setup.sh -h
}

check_host

step "Python environment (.venv)"
[ -x .venv/bin/pip ] || python3 -m venv .venv
export PATH="$PWD/.venv/bin:$PATH" PIP_DISABLE_PIP_VERSION_CHECK=1
pip install -q 'west==1.5.0' 'ninja==1.13.2'

step "Zephyr and modules (app/west.yml)"
# Same result as `west init -l app`, but it also works when this clone is inside
# another workspace, for example a git worktree in a subdirectory.
if [ ! -f .west/config ]; then
	mkdir -p .west
	printf '[manifest]\npath = app\nfile = west.yml\n' >.west/config
fi
west update --narrow -o=--depth=1

step "Zephyr SDK ($SDK_DIR), in the background"
sdk_log=$(mktemp)
install_sdk >"$sdk_log" 2>&1 &
sdk_pid=$!

step "Python packages of Zephyr"
pip install -q -r zephyr/scripts/requirements-base.txt \
	-r modules/hal/espressif/zephyr/requirements.txt

step "Radio blobs"
west blobs fetch --auto-accept --allow-regex "$BLOBS" hal_espressif hal_infineon

step "Waiting for the Zephyr SDK"
wait $sdk_pid || { cat "$sdk_log" >&2; die "the Zephyr SDK was not installed"; }
rm -f "$sdk_log"

printf '\033[32m>> Setup complete. Next: make build\033[0m\n'
