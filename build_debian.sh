#!/bin/bash
set -uo pipefail

codex_VERSION=${1:-}
BUILD_VERSION=${2:-}
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$codex_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <codex_version> <build_version> [architecture]"
    echo "Example: $0 0.180.0 1 arm64"
    echo "Example: $0 0.180.0 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, all"
    exit 1
fi

# Upstream tags the CLI as rust-v<version>.
UPSTREAM_TAG="rust-v${codex_VERSION}"

# Map the Debian architecture to upstream's package tarball. We ship the
# "codex-package" archive, the same layout upstream's own installer puts in
# place: bin/codex (static musl), bin/codex-code-mode-host,
# bin/codex-exec-server, codex-path/rg, codex-resources/bwrap and the voice
# runtime, with codex-package.json at the root. Codex finds its helpers by
# resolving /usr/bin/codex to /usr/lib/codex/bin/codex.
get_codex_package() {
    case "$1" in
        "amd64") echo "codex-package-x86_64-unknown-linux-musl" ;;
        "arm64") echo "codex-package-aarch64-unknown-linux-musl" ;;
        *) echo "" ;;
    esac
}

build_architecture() {
    local build_arch=$1
    local codex_package

    codex_package=$(get_codex_package "$build_arch")
    if [ -z "$codex_package" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $codex_package"

    rm -rf "$codex_package" "${codex_package}.tar.gz" || true

    if ! wget -q "https://github.com/openai/codex/releases/download/${UPSTREAM_TAG}/${codex_package}.tar.gz"; then
        echo "❌ Failed to download $codex_package for $build_arch"
        return 1
    fi

    # The package tarball is flat: bin/, codex-path/, codex-resources/ and
    # codex-package.json at the top level.
    mkdir -p "$codex_package"
    if ! tar -xzf "${codex_package}.tar.gz" -C "$codex_package"; then
        echo "❌ Failed to extract $codex_package for $build_arch"
        return 1
    fi
    rm -f "${codex_package}.tar.gz"

    if [ ! -f "$codex_package/bin/codex" ] || [ ! -f "$codex_package/codex-package.json" ]; then
        echo "❌ Unexpected tarball layout: $codex_package/bin/codex or codex-package.json not found"
        return 1
    fi
    if ! grep -q "\"version\": *\"${codex_VERSION}\"" "$codex_package/codex-package.json"; then
        echo "❌ $codex_package/codex-package.json does not record version ${codex_VERSION}"
        return 1
    fi

    # COPY keeps host modes; normalise them here (a 002 umask would leak
    # group-write into the package) rather than with a chmod layer in the
    # image, which would duplicate ~550 MB.
    chmod -R u=rwX,go=rX "$codex_package"

    # One package for every suite: upstream ships one build per architecture.
    # The fixed ~griffo keeps it below a distro's own build of the same version.
    FULL_VERSION="$codex_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "codex-$build_arch" \
        --build-arg codex_VERSION="$codex_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg CODEX_PACKAGE="$codex_package"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "codex-$build_arch")"
    if ! docker cp "$id:/codex_$FULL_VERSION.deb" - > "./codex_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./codex_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # The image holds a full copy of the package tree; drop it to save disk.
    docker rmi "codex-$build_arch" >/dev/null || true
    rm -rf "$codex_package" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if [ "$ARCH" = "all" ]; then
    echo "🚀 Building codex $codex_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # Upstream publishes Linux builds for x86_64 and aarch64 only.
    ARCHITECTURES=("amd64" "arm64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la codex_*.deb
else
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
