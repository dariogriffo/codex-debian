#!/bin/bash
set -euo pipefail

codex_VERSION=$1
BUILD_VERSION=$2

if [ -z "$codex_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <codex_version> <build_version>"
    echo "Example: $0 0.180.0 1"
    exit 1
fi

PACKAGE_NAME="codex"
ORIG_TARBALL="${PACKAGE_NAME}_${codex_VERSION}.orig.tar.gz"
BUILD_DIR="${PACKAGE_NAME}-${codex_VERSION}"

echo "Creating the source package for codex ${codex_VERSION}-${BUILD_VERSION}..."

# A rebuild of an upstream version already released here (a +N build bump)
# must ship the very same orig tarball: the pool holds one per upstream
# version and reprepro refuses a different one, and nothing guarantees the
# archive download is byte-identical next time. Reuse the earlier release's copy.
if [ ! -f "$ORIG_TARBALL" ]; then
    for ((b = BUILD_VERSION - 1; b >= 1; b--)); do
        if wget -q "https://github.com/dariogriffo/codex-debian/releases/download/${codex_VERSION}%2B${b}/${ORIG_TARBALL}" -O "$ORIG_TARBALL"; then
            echo "  Reusing $ORIG_TARBALL from release ${codex_VERSION}+${b}"
            break
        fi
        rm -f "$ORIG_TARBALL"
    done
fi

# Download upstream source tarball (shared .orig.tar.gz across all distributions)
if [ ! -f "$ORIG_TARBALL" ]; then
    echo "Downloading upstream source from GitHub..."
    wget -q "https://github.com/openai/codex/archive/refs/tags/rust-v${codex_VERSION}.tar.gz" -O "$ORIG_TARBALL"
    echo "  Downloaded $ORIG_TARBALL"
else
    echo "  Using existing $ORIG_TARBALL"
fi

build_source_package() {
    local FULL_VERSION="${codex_VERSION}-${BUILD_VERSION}~griffo"

    echo "  Building source package ${FULL_VERSION}..."

    # Clean and recreate build directory from orig tarball
    rm -rf "$BUILD_DIR" "codex-rust-v${codex_VERSION}"
    tar -xf "$ORIG_TARBALL"
    # GitHub archives of tag rust-v<ver> extract as codex-rust-v<ver>/;
    # rename to match BUILD_DIR
    mv "codex-rust-v${codex_VERSION}" "$BUILD_DIR"

    # Copy Debian packaging directory
    cp -r debian "$BUILD_DIR/"

    # Generate the changelog (overwrites placeholder)
    cat > "$BUILD_DIR/debian/changelog" << EOF2
codex (${FULL_VERSION}) stable; urgency=medium

  * New upstream release ${codex_VERSION}.

 -- Dario Griffo <dariogriffo@gmail.com>  $(date -R)
EOF2

    # Build source package (.dsc + .debian.tar.xz); reuses existing .orig.tar.gz
    dpkg-source -b "$BUILD_DIR"

    rm -rf "$BUILD_DIR"
    echo "    ${FULL_VERSION}"
}

echo ""
# One source package for every suite, as with the binaries (see build_debian.sh).
build_source_package

echo ""
echo "Source packages created successfully!"
echo ""
echo "Generated files:"
ls -la "${PACKAGE_NAME}_"*.dsc "${PACKAGE_NAME}_"*.orig.tar.gz "${PACKAGE_NAME}_"*.debian.tar.xz 2>/dev/null || true
