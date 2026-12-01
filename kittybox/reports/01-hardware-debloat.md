# Phase 01 - Hardware debloat

Remove unrelated graphics and Intel virtualization drivers.

## Script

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
    

## Execution log

    + echo 'Kernel version:'
    Kernel version:
    + make -s -C /home/lillie/Kernels/kittybox/build kernelversion
    7.3.4-gentoo
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_I915
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_XE
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_NOUVEAU
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_RADEON
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_AST
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_MGAG200
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable DRM_GMA500
    + for flag in DRM_I915 DRM_XE DRM_NOUVEAU DRM_RADEON DRM_AST DRM_MGAG200 DRM_GMA500 KVM_INTEL
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --disable KVM_INTEL
    + KCONFIG_CONFIG=/tmp/tmp.J33fJeSoNk/after.config
    + make -C /home/lillie/Kernels/kittybox/build olddefconfig
    make: Entering directory '/home/lillie/Kernels/kittybox/build'
    #
    # configuration written to /tmp/tmp.J33fJeSoNk/after.config
    #
    make: Leaving directory '/home/lillie/Kernels/kittybox/build'
    + echo 'Checking essential hardware and system support'
    Checking essential hardware and system support
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state DRM_AMDGPU
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state DRM_AMDGPU
    + after=m
    + [[ m != m ]]
    + echo 'DRM_AMDGPU preserved: m'
    DRM_AMDGPU preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state DRM_AMD_DC
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state DRM_AMD_DC
    + after=y
    + [[ y != y ]]
    + echo 'DRM_AMD_DC preserved: y'
    DRM_AMD_DC preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state KVM_AMD
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state KVM_AMD
    + after=m
    + [[ m != m ]]
    + echo 'KVM_AMD preserved: m'
    KVM_AMD preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state BLK_DEV_NVME
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state BLK_DEV_NVME
    + after=y
    + [[ y != y ]]
    + echo 'BLK_DEV_NVME preserved: y'
    BLK_DEV_NVME preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state EXT4_FS
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state EXT4_FS
    + after=y
    + [[ y != y ]]
    + echo 'EXT4_FS preserved: y'
    EXT4_FS preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state EFI
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state EFI
    + after=y
    + [[ y != y ]]
    + echo 'EFI preserved: y'
    EFI preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state EFI_STUB
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state EFI_STUB
    + after=y
    + [[ y != y ]]
    + echo 'EFI_STUB preserved: y'
    EFI_STUB preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state DEVTMPFS
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state DEVTMPFS
    + after=y
    + [[ y != y ]]
    + echo 'DEVTMPFS preserved: y'
    DEVTMPFS preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state MODULES
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state MODULES
    + after=y
    + [[ y != y ]]
    + echo 'MODULES preserved: y'
    MODULES preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state MT7921E
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state MT7921E
    + after=m
    + [[ m != m ]]
    + echo 'MT7921E preserved: m'
    MT7921E preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state R8169
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state R8169
    + after=m
    + [[ m != m ]]
    + echo 'R8169 preserved: m'
    R8169 preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state BT_HCIBTUSB
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state BT_HCIBTUSB
    + after=m
    + [[ m != m ]]
    + echo 'BT_HCIBTUSB preserved: m'
    BT_HCIBTUSB preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state USB_XHCI_HCD
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state USB_XHCI_HCD
    + after=y
    + [[ y != y ]]
    + echo 'USB_XHCI_HCD preserved: y'
    USB_XHCI_HCD preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state SND_HDA_INTEL
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state SND_HDA_INTEL
    + after=m
    + [[ m != m ]]
    + echo 'SND_HDA_INTEL preserved: m'
    SND_HDA_INTEL preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state SND_HDA_CODEC_REALTEK
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state SND_HDA_CODEC_REALTEK
    + after=m
    + [[ m != m ]]
    + echo 'SND_HDA_CODEC_REALTEK preserved: m'
    SND_HDA_CODEC_REALTEK preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state THINKPAD_ACPI
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state THINKPAD_ACPI
    + after=m
    + [[ m != m ]]
    + echo 'THINKPAD_ACPI preserved: m'
    THINKPAD_ACPI preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state HID_WACOM
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state HID_WACOM
    + after=m
    + [[ m != m ]]
    + echo 'HID_WACOM preserved: m'
    HID_WACOM preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state FUSE_FS
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state FUSE_FS
    + after=m
    + [[ m != m ]]
    + echo 'FUSE_FS preserved: m'
    FUSE_FS preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state ZRAM
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state ZRAM
    + after=m
    + [[ m != m ]]
    + echo 'ZRAM preserved: m'
    ZRAM preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state SWAP
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state SWAP
    + after=y
    + [[ y != y ]]
    + echo 'SWAP preserved: y'
    SWAP preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state CGROUPS
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state CGROUPS
    + after=y
    + [[ y != y ]]
    + echo 'CGROUPS preserved: y'
    CGROUPS preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state NAMESPACES
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state NAMESPACES
    + after=y
    + [[ y != y ]]
    + echo 'NAMESPACES preserved: y'
    NAMESPACES preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state SECCOMP
    + before=y
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state SECCOMP
    + after=y
    + [[ y != y ]]
    + echo 'SECCOMP preserved: y'
    SECCOMP preserved: y
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state VFAT_FS
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state VFAT_FS
    + after=m
    + [[ m != m ]]
    + echo 'VFAT_FS preserved: m'
    VFAT_FS preserved: m
    + for flag in DRM_AMDGPU DRM_AMD_DC KVM_AMD BLK_DEV_NVME EXT4_FS EFI EFI_STUB DEVTMPFS MODULES MT7921E R8169 BT_HCIBTUSB USB_XHCI_HCD SND_HDA_INTEL SND_HDA_CODEC_REALTEK THINKPAD_ACPI HID_WACOM FUSE_FS ZRAM SWAP CGROUPS NAMESPACES SECCOMP VFAT_FS TUN
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/before.config --state TUN
    + before=m
    ++ /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.J33fJeSoNk/after.config --state TUN
    + after=m
    + [[ m != m ]]
    + echo 'TUN preserved: m'
    TUN preserved: m
    + set +x
    
    === BEFORE ===
    Built-in: 3110
    Modules:  4888
    
    === AFTER ===
    Built-in: 3088
    Modules:  4863
    
    === CONFIGURATION DIFF ===
    -ARCH_KEEP_MEMBLOCK y
    -DRM_DISPLAY_DP_TUNNEL y
    -DRM_GPUSVM m
    -DRM_GPUVM m
    -DRM_I915_CAPTURE_ERROR y
    -DRM_I915_COMPRESS_ERROR y
    -DRM_I915_DEBUG n
    -DRM_I915_DEBUG_GUC n
    -DRM_I915_DEBUG_MMIO n
    -DRM_I915_DEBUG_RUNTIME_PM n
    -DRM_I915_DEBUG_VBLANK_EVADE n
    -DRM_I915_DEBUG_WAKEREF n
    -DRM_I915_DP_TUNNEL y
    -DRM_I915_FENCE_TIMEOUT 10000
    -DRM_I915_FORCE_PROBE ""
    -DRM_I915_GVT y
    -DRM_I915_GVT_KVMGT m
    -DRM_I915_HEARTBEAT_INTERVAL 2500
    -DRM_I915_KUNIT_TEST m
    -DRM_I915_LOW_LEVEL_TRACEPOINTS n
    -DRM_I915_MAX_REQUEST_BUSYWAIT 8000
    -DRM_I915_PREEMPT_TIMEOUT 640
    -DRM_I915_PREEMPT_TIMEOUT_COMPUTE 7500
    -DRM_I915_PXP y
    -DRM_I915_REPLAY_GPU_HANGS_API n
    -DRM_I915_REQUEST_TIMEOUT 20000
    -DRM_I915_SELFTEST n
    -DRM_I915_STOP_TIMEOUT 100
    -DRM_I915_SW_FENCE_CHECK_DAG n
    -DRM_I915_SW_FENCE_DEBUG_OBJECTS n
    -DRM_I915_TIMESLICE_DURATION 1
    -DRM_I915_USERFAULT_AUTOSUSPEND 250
    -DRM_I915_USERPTR y
    -DRM_I915_WERROR n
    -DRM_MIPI_DSI y
    -DRM_NOUVEAU_BACKLIGHT y
    -DRM_NOUVEAU_CH7006 m
    -DRM_NOUVEAU_SIL164 m
    -DRM_NOUVEAU_SVM n
    -DRM_PANEL_FOCALTECH_OTA7290B m
    -DRM_PANEL_RASPBERRYPI_TOUCHSCREEN n
    -DRM_RADEON_USERPTR y
    -DRM_XE_DEBUG n
    -DRM_XE_DEBUG_MEM n
    -DRM_XE_DEBUG_MEMIRQ n
    -DRM_XE_DEBUG_SRIOV n
    -DRM_XE_DEBUG_VM n
    -DRM_XE_DISPLAY y
    -DRM_XE_DP_TUNNEL y
    -DRM_XE_ENABLE_SCHEDTIMEOUT_LIMIT y
    -DRM_XE_FORCE_PROBE ""
    -DRM_XE_GPUSVM y
    -DRM_XE_JOB_TIMEOUT_MAX 10000
    -DRM_XE_JOB_TIMEOUT_MIN 1
    -DRM_XE_KUNIT_TEST n
    -DRM_XE_PAGEMAP y
    -DRM_XE_PREEMPT_TIMEOUT 640000
    -DRM_XE_PREEMPT_TIMEOUT_MAX 10000000
    -DRM_XE_PREEMPT_TIMEOUT_MIN 1
    -DRM_XE_TIMESLICE_MAX 10000000
    -DRM_XE_TIMESLICE_MIN 1
    -DRM_XE_USERPTR_INVAL_INJECT n
    -DRM_XE_WERROR n
    -HDMI_LPE_AUDIO m
    -INTEL_MEI_GSC m
    -INTEL_MEI_GSC_PROXY m
    -INTEL_MEI_HDCP m
    -INTEL_MEI_LB m
    -INTEL_MEI_PXP m
    -INTEL_TDX_HOST y
    -KVM_EXTERNAL_WRITE_TRACKING y
    -KVM_INTEL_PROVE_VE n
    -KVM_INTEL_TDX y
    -MTD_INTEL_DG m
    -NOUVEAU_DEBUG 5
    -NOUVEAU_DEBUG_DEFAULT 3
    -NOUVEAU_DEBUG_MMU n
    -NOUVEAU_DEBUG_PUSH n
    -SND_HDA_I915 y
    -TDX_HOST_SERVICES m
    -VFIO_MDEV m
    -VMAP_PFN y
    -X86_SGX_KVM y
    -XE_VFIO_PCI m
     DRM_AST m -> n
     DRM_GMA500 m -> n
     DRM_I915 m -> n
     DRM_MGAG200 m -> n
     DRM_NOUVEAU m -> n
     DRM_RADEON m -> n
     DRM_XE m -> n
     KVM_INTEL m -> n
