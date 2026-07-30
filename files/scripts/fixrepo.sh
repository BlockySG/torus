#!/bin/bash
set -oue pipefail

# Step 1: Force-disable any repository that isn't part of the core Fedora OS
if [ -d /etc/yum.repos.d ]; then
    # Disable third-party repo files by changing enabled=1 to enabled=0
    find /etc/yum.repos.d/ -type f -name "*.repo" ! -name "fedora*.repo" -exec sed -i 's/enabled=1/enabled=0/g' {} +
fi

# Step 2: Ensure the official, fundamental Fedora repositories are active
# (This catches 'fedora', 'fedora-updates', and 'fedora-modular')
find /etc/yum.repos.d/ -type f -name "fedora*.repo" -exec sed -i 's/enabled=0/enabled=1/g' {} +

# Step 3: Hard-wipe the local DNF metadata cache so it re-syncs cleanly
dnf clean all
