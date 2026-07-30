#!/bin/bash
set -xoue pipefail

echo "=== [TORUSOS REPOSITORY SANITIZATION START] ==="

TARGET_DIRS=(
    "/etc/yum.repos.d"
    "/usr/share/yum.repos.d"
    "/etc/dnf/repos.override.d"
)

# Isolate or neutralize non-official repositories
for DIR in "${TARGET_DIRS[@]}"; do
    if [ -d "$DIR" ]; then
        echo "--> Processing directory: $DIR"
        
        # List what files are present for debugging tracking
        ls -la "$DIR"
        
        if [ "$DIR" = "/etc/yum.repos.d" ] || [ "$DIR" = "/etc/dnf/repos.override.d" ]; then
            echo "  > Folder is writable. Moving non-official configurations..."
            mkdir -p /tmp/disabled-repos
            # Redirect errors to stdout cleanly to avoid pipeline halts
            find "$DIR" -type f ! -name "fedora*.repo" -exec echo "  [MOVE] {}" \; -exec mv {} /tmp/disabled-repos/ \; 2>/dev/null || true
        else
            echo "  > Folder may be READ-ONLY (/usr/share). Force-disabling files in-place instead..."
            # Using sed inside read-only layers works if handled during container assembly layers
            find "$DIR" -type f ! -name "fedora*.repo" -exec echo "  [DISABLE] {}" \; -exec sed -i 's/enabled=1/enabled=0/g' {} + 2>/dev/null || true
        fi
    else
        echo "--> Path not present in base image: $DIR (Skipping)"
    fi
done

# Clean the global configuration file of embedded repository blocks
if [ -f /etc/dnf/dnf.conf ]; then
    echo "--> Purging global dnf.conf file blocks..."
    cat /etc/dnf/dnf.conf
    sed -i '/^\[main\]/!d' /etc/dnf/dnf.conf
    echo -e "\ngpgcheck=1\nclean_requirements_on_remove=True\nbest=False\nskip_if_unavailable=True\nverbose=1" >> /etc/dnf/dnf.conf
    echo "--> Sanitized dnf.conf output:"
    cat /etc/dnf/dnf.conf
fi

echo "--> Hard-wiping dnf metadata and caches..."
dnf clean all

echo "=== [TORUSOS REPOSITORY SANITIZATION COMPLETE] ==="
