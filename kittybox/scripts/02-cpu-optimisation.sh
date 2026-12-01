#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

build="$PWD/kittybox/build"
cfg="kittybox/configs/kittybox.config"
stage="02-cpu-optimisation"
script="kittybox/scripts/$stage.sh"
report="kittybox/reports/$stage.md"
log="kittybox/logs/$stage.log"

test -f "$cfg"
test -x "$build/scripts/config"

if ! git diff --quiet HEAD -- "$cfg"; then
    echo "Commit existing configuration changes first."
    exit 1
fi

mkdir -p kittybox/logs kittybox/reports

tmp=$(mktemp -d)
trap "rm -rf \"$tmp\"" EXIT

cp "$cfg" "$tmp/before.config"
cp "$cfg" "$tmp/after.config"

(
    echo "=== PHASE 02: CPU OPTIMISATION ==="
    echo "Kernel version: $(make -s -C "$build" kernelversion)"

    set -x

    "$build/scripts/config" --file "$tmp/after.config" \
        --set-str LOCALVERSION "-kittybox" \
        --disable LOCALVERSION_AUTO \
        --enable X86_NATIVE_CPU \
        --disable MAXSMP \
        --set-val NR_CPUS 16 \
        --enable SMP \
        --enable SCHED_SMT \
        --enable SCHED_MC \
        --disable NUMA \
        --disable NUMA_BALANCING \
        --disable HZ_100 \
        --disable HZ_250 \
        --disable HZ_300 \
        --enable HZ_1000 \
        --disable PREEMPT_LAZY \
        --enable PREEMPT \
        --enable PREEMPT_DYNAMIC \
        --enable HIGH_RES_TIMERS \
        --enable X86_AMD_PSTATE \
        --enable IA32_EMULATION

    KCONFIG_CONFIG="$tmp/after.config" \
        make -C "$build" olddefconfig

    set +x

    echo
    echo "=== VALIDATING CPU CONFIGURATION ==="

    for flag in \
        X86_NATIVE_CPU \
        SMP \
        SCHED_SMT \
        SCHED_MC \
        PREEMPT \
        PREEMPT_DYNAMIC \
        HIGH_RES_TIMERS \
        X86_AMD_PSTATE \
        IA32_EMULATION
    do
        grep -Fx "CONFIG_$flag=y" "$tmp/after.config"
    done

    grep -Fx "CONFIG_NR_CPUS=16" "$tmp/after.config"
    grep -Fx "CONFIG_HZ=1000" "$tmp/after.config"

    for flag in MAXSMP NUMA NUMA_BALANCING
    do
        if grep -Eq "^CONFIG_$flag=(y|m)$" "$tmp/after.config"; then
            echo "Unexpected enabled option: $flag"
            exit 1
        fi

        echo "$flag disabled"
    done

    echo
    echo "=== CHECKING ESSENTIAL FEATURES ==="

    for flag in \
        DRM_AMDGPU \
        KVM_AMD \
        AMD_IOMMU \
        MT7921E \
        R8169 \
        BLK_DEV_NVME \
        EXT4_FS \
        EFI \
        MODULES \
        CGROUPS \
        NAMESPACES \
        SECCOMP \
        SWAP \
        ZRAM \
        SUSPEND
    do
        before=$("$build/scripts/config" --file "$tmp/before.config" --state "$flag")
        after=$("$build/scripts/config" --file "$tmp/after.config" --state "$flag")

        if [[ "$before" != "$after" ]]; then
            echo "Unexpected change: $flag ($before -> $after)"
            exit 1
        fi

        echo "$flag preserved: $after"
    done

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

    echo
    echo "Phase 02 validation passed."

) 2>&1 | tee "$log"

cp "$tmp/after.config" "$cfg"
cp "$cfg" "$build/.config"

{
    echo "# Phase 02 - CPU optimisation"
    echo
    echo "Hardware target: AMD Ryzen 5 5500U, Zen 2."
    echo
    echo "## Script"
    echo
    sed "s/^/    /" "$script"
    echo
    echo "## Execution log"
    echo
    sed "s/^/    /" "$log"
} > "$report"

git add -- "$cfg" "$script" "$report" "$log"
git commit --only -m "Phase 02: Optimise CPU topology and scheduler" -- "$cfg" "$script" "$report" "$log"

git show --stat HEAD

