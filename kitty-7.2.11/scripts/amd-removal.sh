
#!/usr/bin/env bash
set -euo pipefail

cd "$HOME/Projects/kernel/kitty-7.2.11"

# Check prerequisites before changing anything.
if [[ ! -f working/.config ]]; then
    echo "ERROR: working/.config not found. Nothing changed."
    exit 1
fi

if [[ ! -x working/scripts/config ]]; then
    echo "ERROR: working/scripts/config not found. Nothing changed."
    exit 1
fi

if [[ ! -f base/base-config ]]; then
    echo "ERROR: base/base-config not found. Nothing changed."
    exit 1
fi

mkdir -p changes

# Record the config immediately before this batch, outside the project.
before_config="$(mktemp)"
cp working/.config "$before_config"

cleanup() {
    rm -f "$before_config"
}
trap cleanup EXIT

# Disable AMD-specific CPU frequency drivers and AMD Radeon GPU support.
(
    cd working
    ./scripts/config --disable X86_AMD_PSTATE
    ./scripts/config --disable X86_AMD_PSTATE_UT
    ./scripts/config --disable X86_POWERNOW_K8
    ./scripts/config --disable X86_AMD_FREQ_SENSITIVITY
    ./scripts/config --disable DRM_AMDGPU

    # Resolve Kconfig dependencies.
    make olddefconfig
)

# Save this batch's exact diff, including dependency-driven changes.
diff -u "$before_config" working/.config \
    > changes/amd-hardware-drivers.diff || diff_status=$?

if [[ "${diff_status:-0}" -gt 1 ]]; then
    echo "ERROR: Failed to generate the config diff."
    exit 1
fi

# Write the human-readable change record.
cat > changes/amd-hardware-drivers.txt <<EOF
AMD HARDWARE DRIVERS
====================

Date: $(date '+%Y-%m-%d %H:%M:%S')
Kernel source: Linux 7.2.11
Status: Applied to working/.config; not compiled or tested

PURPOSE
Remove AMD-specific CPU frequency drivers and AMD Radeon GPU support.

OPTIONS TARGETED
- CONFIG_X86_AMD_PSTATE
- CONFIG_X86_AMD_PSTATE_UT
- CONFIG_X86_POWERNOW_K8
- CONFIG_X86_AMD_FREQ_SENSITIVITY
- CONFIG_DRM_AMDGPU

RATIONALE
This laptop uses an Intel N150 CPU and Intel integrated graphics.

OPTIONS THAT MUST REMAIN ENABLED
- CONFIG_X86_64
- CONFIG_X86_INTEL_PSTATE
- CONFIG_DRM_I915

VERIFICATION
Review the accompanying diff for direct and dependency-driven changes.
Confirm x86-64 architecture, Intel CPU scaling and Intel graphics remain enabled.

BUILD STATUS
Not compiled, installed or boot-tested.

DIFF FILE
changes/amd-hardware-drivers.diff
EOF

echo "Created:"
echo "  changes/amd-hardware-drivers.txt"
echo "  changes/amd-hardware-drivers.diff"
echo
echo "Config changes from this batch:"
cat changes/amd-hardware-drivers.diff

echo
echo "Critical option check:"
grep -E '^(CONFIG_X86_64|CONFIG_X86_INTEL_PSTATE|CONFIG_DRM_I915)=' \
    working/.config || true
