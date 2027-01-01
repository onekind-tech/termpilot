#!/bin/sh
# Installs the termpilot binary for this machine.
#
#   curl -fsSL https://raw.githubusercontent.com/onekind-tech/termpilot/main/install.sh | sh
#
# TERMPILOT_VERSION       release tag to install, such as v0.1.0 (default: the latest)
# TERMPILOT_INSTALL_DIR   where to put the binary (default: ~/.local/bin)
# TERMPILOT_DOWNLOAD_URL  folder URL to download from, for mirrors and testing
set -eu

fail() {
    echo "termpilot: $*" >&2
    exit 1
}

# Everything runs from main, called on the last line, so a cut-off download does nothing.
main() {
    os=$(uname -s)
    arch=$(uname -m)
    case "$os" in
        Darwin)
            # A shell under Rosetta reports x86_64 on Apple Silicon.
            [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ] || fail "Intel Macs are not supported"
            macos=$(sw_vers -productVersion)
            [ "${macos%%.*}" -ge 15 ] || fail "macOS 15 or newer is needed, this is $macos"
            target=macos-arm64
            ;;
        Linux)
            case "$arch" in
                x86_64 | amd64) target=linux-x64 ;;
                aarch64 | arm64) target=linux-arm64 ;;
                *) fail "no binary for Linux on $arch" ;;
            esac
            ;;
        *) fail "no binary for $os" ;;
    esac

    releases=https://github.com/onekind-tech/termpilot/releases
    if [ -n "${TERMPILOT_DOWNLOAD_URL:-}" ]; then
        url=$TERMPILOT_DOWNLOAD_URL
    elif [ -n "${TERMPILOT_VERSION:-}" ]; then
        url=$releases/download/$TERMPILOT_VERSION
    else
        url=$releases/latest/download
    fi

    command -v curl >/dev/null || fail "curl is needed"
    dir=${TERMPILOT_INSTALL_DIR:-$HOME/.local/bin}
    mkdir -p "$dir"
    dir=$(cd "$dir" && pwd)
    # Inside the install folder, so the final mv replaces the old binary in one step.
    tmp=$(mktemp -d "$dir/.termpilot.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    trap 'exit 1' HUP INT TERM

    name=termpilot-$target
    echo "Downloading $name"
    curl -fsSL "$url/$name" -o "$tmp/$name" || fail "could not download $url/$name"
    curl -fsSL "$url/SHA256SUMS" -o "$tmp/SHA256SUMS" || fail "could not download $url/SHA256SUMS"

    want=$(awk -v name="$name" '$2 == name { print $1 }' "$tmp/SHA256SUMS")
    if command -v sha256sum >/dev/null; then
        got=$(sha256sum "$tmp/$name")
    else
        got=$(shasum -a 256 "$tmp/$name")
    fi
    [ -n "$want" ] && [ "$want" = "${got%% *}" ] || fail "checksum mismatch for $name, nothing was installed"

    chmod 755 "$tmp/$name"
    "$tmp/$name" --help >/dev/null || fail "$name does not run on this machine, nothing was installed"
    mv -f "$tmp/$name" "$dir/termpilot"

    echo "Installed $dir/termpilot"
    echo
    echo "Add it to Claude Code:"
    echo "  claude mcp add termpilot -- \"$dir/termpilot\" mcp"
    case ":$PATH:" in
        *":$dir:"*) ;;
        *) echo && echo "$dir is not on your PATH. Add it to run termpilot by name." ;;
    esac
}

main "$@"
