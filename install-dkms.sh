#!/usr/bin/env bash
set -euo pipefail

# Configuration
PACKAGE="tuxedo-drivers"
VERSION="personal-local"
KERNEL="$(uname -r)"
SOURCE_DIR="/usr/src/${PACKAGE}-${VERSION}"

# Locate repository
REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

echo "========================================"
echo " TUXEDO drivers DKMS installer"
echo "========================================"
echo "Source:  $REPO_DIR"
echo "Kernel:  $KERNEL"
echo "Version: $VERSION"
echo

# Check kernel development files
if [[ ! -d "/usr/src/kernels/$KERNEL" ]]; then
    echo "Missing kernel development files."
    echo "Install them with:"
    echo "sudo dnf install kernel-devel-$KERNEL dkms gcc make"
    exit 1
fi

# Find DKMS configuration
if [[ -f "$REPO_DIR/dkms.conf" ]]; then
    DKMS_CONF="$REPO_DIR/dkms.conf"
elif [[ -f "/usr/src/tuxedo-drivers-personal-1/dkms.conf" ]]; then
    DKMS_CONF="/usr/src/tuxedo-drivers-personal-1/dkms.conf"
else
    echo "ERROR: Cannot find dkms.conf"
    exit 1
fi

echo "Using DKMS configuration: $DKMS_CONF"

# Remove previous installation of this personal version
sudo dkms remove -m "$PACKAGE" -v "$VERSION" --all 2>/dev/null || true

# Prepare source directory
sudo rm -rf "$SOURCE_DIR"
sudo mkdir -p "$SOURCE_DIR"

# Copy current repository
sudo cp -a "$REPO_DIR/." "$SOURCE_DIR/"

# Install DKMS configuration
sudo cp "$DKMS_CONF" "$SOURCE_DIR/dkms.conf"

# Set our package version
sudo sed -i \
    "s/^PACKAGE_VERSION=.*/PACKAGE_VERSION=\"$VERSION\"/" \
    "$SOURCE_DIR/dkms.conf"

# Register with DKMS
echo
echo "Registering DKMS module..."
sudo dkms add -m "$PACKAGE" -v "$VERSION"

# Build for currently running kernel
echo
echo "Building for kernel $KERNEL..."
sudo dkms build -m "$PACKAGE" -v "$VERSION" -k "$KERNEL"

# Install
echo
echo "Installing modules..."
sudo dkms install -m "$PACKAGE" -v "$VERSION" -k "$KERNEL"

# Show status
echo
echo "========================================"
echo " DKMS installation status"
echo "========================================"

sudo dkms status -m "$PACKAGE" -v "$VERSION"

echo
echo "Installed module information:"
modinfo -k "$KERNEL" tuxedo_keyboard | head -20

echo
echo "Done! DKMS installation completed."
echo "A reboot may be necessary to load the updated modules."
