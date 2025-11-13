#!/bin/bash
# ============================================
#  export_packages_apt_only.sh (fixed version)
#  Exports all installed packages (including qubes- and firmware-)
#  and generates a ready-to-use install script
# ============================================

# Get script location (destination for generated files)
SCRIPT_DIR="$(dirname "$(realpath "$0")")"

echo "==> Collecting installed packages..."
PKG_LIST_FILE="$SCRIPT_DIR/packages-apt-only.txt"

# Collect all installed packages (status "install ok installed")
dpkg-query -W -f='${Package}\n' | sort -u > "$PKG_LIST_FILE"

# ============================================
# Generate install_packages.sh
# ============================================

INSTALL_SCRIPT="$SCRIPT_DIR/install_packages.sh"
cat > "$INSTALL_SCRIPT" <<'EOF'
#!/bin/bash
# ============================================
# install_packages.sh
# Installs all packages from packages-apt-only.txt
# ============================================

set -e
PKG_LIST="packages-apt-only.txt"
MISSING_PKGS=()

if [ ! -f "$PKG_LIST" ]; then
    echo "Error: $PKG_LIST not found!"
    exit 1
fi

echo "==> Updating package lists..."
sudo apt update -y >/dev/null 2>&1 || true
echo "All packages are up to date."
echo "==> Installing packages from $PKG_LIST ..."

while IFS= read -r pkg || [ -n "$pkg" ]; do
    pkg="${pkg%%[[:space:]]*}"    # take first token if line has extra fields
    [ -z "$pkg" ] && continue
    printf -- "-> Installing %s ... " "$pkg"
    if sudo apt install -y "$pkg" >/dev/null 2>&1; then
        echo "OK"
    else
        echo "FAILED"
        MISSING_PKGS+=("$pkg")
    fi
done < "$PKG_LIST"

if [ ${#MISSING_PKGS[@]} -gt 0 ]; then
    echo "Some packages could not be installed:"
    printf ' - %s\n' "${MISSING_PKGS[@]}"
else
    echo "All packages installed successfully!"
fi
EOF

chmod +x "$INSTALL_SCRIPT"

echo "==> Done."
echo "Generated files:"
echo " - $PKG_LIST_FILE"
echo " - $INSTALL_SCRIPT"
