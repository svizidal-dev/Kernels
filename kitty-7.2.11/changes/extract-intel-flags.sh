
#!/usr/bin/env bash
set -eu

ROOT="$HOME/Projects/kernel/kitty-7.2.11"
BASE="$ROOT/base/base-config"
OUT="$ROOT/changes/intel-flags-from-base.txt"

if [[ ! -f "$BASE" ]]; then
    echo "ERROR: Base config not found: $BASE"
    exit 1
fi

{
    echo "Intel-related flags extracted from the known-good base config"
    echo "Source: $BASE"
    echo "Generated: $(date)"
    echo
    echo "=== Matching CONFIG entries (original values preserved) ==="
    grep -E '^CONFIG_.*(INTEL|I915|IWL|XE_|SOF|THUNDERBOLT|MEI|ISH|ISHTP|LPSS|VMD|PUNIT|IOSF|PMC|PMT|VSEC|TCO|IGEN6|RAPL|TURBO|HFI|IPU|AUDIO_SOF|SND_SOC_SOF|PINCTRL_ALDERLAKE|INTEL_HID|INTEL_PMC|INTEL_PMT|INTEL_VSEC)' "$BASE" || true
} > "$OUT"

echo "Saved report to: $OUT"
echo "Matching entries: $(grep -c '^CONFIG_' "$OUT" || true)"
