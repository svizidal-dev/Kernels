#!/usr/bin/env bash
set -euo pipefail

root=$(git rev-parse --show-toplevel)
cd "$root"

build="$root/kittybox/build"
cfg="kittybox/configs/kittybox.config"
script="kittybox/scripts/01-hardware-debloat.sh"
report="kittybox/reports/01-hardware-debloat.md"

test -f "$cfg"
test -x "$build/scripts/config"
test -f "$build/Makefile"

if ! git diff --quiet HEAD -- "$cfg"; then
    echo "Commit existing configuration changes first."
    exit 1
fi

tmp=$(mktemp -d)
trap "rm -rf \"$tmp\"" EXIT

cp "$cfg" "$tmp/before.config"
cp "$cfg" "$tmp/after.config"

(
    set -x

    echo "Kernel version:"
    make -s -C "$build" kernelversion

    for flag in \
        DRM_I915 \
        DRM_XE \
        DRM_NOUVEAU \
        DRM_RADEON \
        DRM_AST \
        DRM_MGAG200 \
        DRM_GMA500 \
        KVM_INTEL
    do
        "$build/scripts/config" --file "$tmp/after.config" --disable "$flag"
    done

    KCONFIG_CONFIG="$tmp/after.config" make -C "$build" olddefconfig

    echo "Checking essential hardware and system support"

    for flag in \
        DRM_AMDGPU \
        DRM_AMD_DC \
        KVM_AMD \
        BLK_DEV_NVME \
        EXT4_FS \
        EFI \
        EFI_STUB \
        DEVTMPFS \
        MODULES \
        MT7921E \
        R8169 \
        BT_HCIBTUSB \
        USB_XHCI_HCD \
        SND_HDA_INTEL \
        SND_HDA_CODEC_REALTEK \
        THINKPAD_ACPI \
        HID_WACOM \
        FUSE_FS \
        ZRAM \
        SWAP \
        CGROUPS \
        NAMESPACES \
        SECCOMP \
        VFAT_FS \
        TUN
    do
        before=$("$build/scripts/config" --file "$tmp/before.config" --state "$flag")
        after=$("$build/scripts/config" --file "$tmp/after.config" --state "$flag")

        if [[ "$before" != "$after" ]]; then
            echo "Unexpected change: $flag ($before -> $after)"
            exit 1
        fi

        echo "$flag preserved: $after"
    done

    set +x

    echo
    echo "=== BEFORE ==="
    echo "Built-in: $(grep -c "=y$" "$tmp/before.config" || true)"
    echo "Modules:  $(grep -c "=m$" "$tmp/before.config" || true)"

    echo
    echo "=== AFTER ==="
    echo "Built-in: $(grep -c "=y$" "$tmp/after.config" || true)"
    echo "Modules:  $(grep -c "=m$" "$tmp/after.config" || true)"

    echo
    echo "=== CONFIGURATION DIFF ==="
    "$build/scripts/diffconfig" "$tmp/before.config" "$tmp/after.config"

) 2>&1 | tee "$tmp/run.log"

cp "$tmp/after.config" "$cfg"
cp "$cfg" "$build/.config"

{
    echo "# Phase 01 - Hardware debloat"
    echo
    echo "Remove unrelated graphics and Intel virtualization drivers."
    echo
    echo "## Script"
    echo
    sed "s/^/    /" "$script"
    echo
    echo "## Execution log"
    echo
    sed "s/^/    /" "$tmp/run.log"
} > "$report"

git add -- "$cfg" "$script" "$report"
git commit --only -m "Phase 01: Remove unrelated GPU and Intel KVM drivers" -- "$cfg" "$script" "$report"
git show --stat HEAD

