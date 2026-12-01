# Phase 02 - CPU optimisation

Hardware target: AMD Ryzen 5 5500U, Zen 2.

## Script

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
    

## Execution log

    === PHASE 02: CPU OPTIMISATION ===
    Kernel version: 7.3.4-gentoo
    + /home/lillie/Kernels/kittybox/build/scripts/config --file /tmp/tmp.x3kipzPNpO/after.config --set-str LOCALVERSION -kittybox --disable LOCALVERSION_AUTO --enable X86_NATIVE_CPU --disable MAXSMP --set-val NR_CPUS 16 --enable SMP --enable SCHED_SMT --enable SCHED_MC --disable NUMA --disable NUMA_BALANCING --disable HZ_100 --disable HZ_250 --disable HZ_300 --enable HZ_1000 --disable PREEMPT_LAZY --enable PREEMPT --enable PREEMPT_DYNAMIC --enable HIGH_RES_TIMERS --enable X86_AMD_PSTATE --enable IA32_EMULATION
    + KCONFIG_CONFIG=/tmp/tmp.x3kipzPNpO/after.config
    + make -C /home/lillie/Kernels/kittybox/build olddefconfig
    make: Entering directory '/home/lillie/Kernels/kittybox/build'
    #
    # configuration written to /tmp/tmp.x3kipzPNpO/after.config
    #
    make: Leaving directory '/home/lillie/Kernels/kittybox/build'
    + set +x
    
    === VALIDATING CPU CONFIGURATION ===
    CONFIG_X86_NATIVE_CPU=y
    CONFIG_SMP=y
    CONFIG_SCHED_SMT=y
    CONFIG_SCHED_MC=y
    CONFIG_PREEMPT=y
    CONFIG_PREEMPT_DYNAMIC=y
    CONFIG_HIGH_RES_TIMERS=y
    CONFIG_X86_AMD_PSTATE=y
    CONFIG_IA32_EMULATION=y
    CONFIG_NR_CPUS=16
    CONFIG_HZ=1000
    MAXSMP disabled
    NUMA disabled
    NUMA_BALANCING disabled
    
    === CHECKING ESSENTIAL FEATURES ===
    DRM_AMDGPU preserved: m
    KVM_AMD preserved: m
    AMD_IOMMU preserved: y
    MT7921E preserved: m
    R8169 preserved: m
    BLK_DEV_NVME preserved: y
    EXT4_FS preserved: y
    EFI preserved: y
    MODULES preserved: y
    CGROUPS preserved: y
    NAMESPACES preserved: y
    SECCOMP preserved: y
    SWAP preserved: y
    ZRAM preserved: m
    SUSPEND preserved: y
    
    === BEFORE ===
    Built-in: 3088
    Modules:  4863
    
    === AFTER ===
    Built-in: 3068
    Modules:  4860
    
    === CONFIGURATION DIFF ===
    -ACPI_HMAT y
    -ACPI_NUMA y
    -ACPI_TABLE_LIB y
    -AMD_NUMA y
    -CMA_SIZE_PERNUMA y
    -CPUMASK_OFFSTACK y
    -CXL_ACPI m
    -DEV_DAX_HMEM m
    -DEV_DAX_HMEM_DEVICES y
    -DMA_NUMA_CMA y
    -EFI_SOFT_RESERVE y
    -FUTEX_MPOL y
    -HMEM_REPORTING y
    -NODES_SHIFT 10
    -NUMA_BALANCING y
    -NUMA_BALANCING_DEFAULT_ENABLED y
    -NUMA_EMU n
    -NUMA_KEEP_MEMINFO y
    -NUMA_MEMBLKS y
    -NUMA_MIGRATION y
    -USE_PERCPU_NUMA_NODE_ID y
    -UV_MMTIMER m
    -UV_SYSFS n
    -X86_64_ACPI_NUMA y
    -X86_NUMACHIP y
    -X86_UV y
     HZ 300 -> 1000
     HZ_1000 n -> y
     HZ_300 y -> n
     LOCALVERSION "-gentoo-dist-bin" -> "-kittybox"
     MAXSMP y -> n
     NR_CPUS 8192 -> 16
     NR_CPUS_DEFAULT 8192 -> 64
     NR_CPUS_RANGE_BEGIN 8192 -> 2
     NR_CPUS_RANGE_END 8192 -> 512
     NUMA y -> n
     PREEMPT n -> y
     PREEMPT_LAZY y -> n
     X86_NATIVE_CPU n -> y
    +ARCH_SUPPORTS_KMAP_LOCAL_FORCE_MAP y
    +DEBUG_KMAP_LOCAL_FORCE_MAP n
    
    Phase 02 validation passed.
