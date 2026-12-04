#!/usr/bin/env bash
set -euo pipefail
# run-example.sh — build and flash a driver example
# Usage: scripts/run-example.sh <example> [hal_dir [idf_dir]]
#   example: {driver}_{chip}_{name}  e.g. hal_c6_rainbow, idf_c3_rainbow
# With SAVE_IMAGE=<file> set, nothing is flashed: the same build is written to <file> as one
# merged flash image (bootloader, partition table, app) for `just bench-submit`.
#
# NOTE: This script is invoked by justfile recipes (e.g. `just run-example`).
# User-facing error messages intentionally reference `just` commands, not this
# script path, because `just` is the public interface.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
. "$SCRIPT_DIR/lib.sh"

if [ $# -lt 1 ]; then
    printf 'Usage: %s <example> [hal_dir [idf_dir]]\n  example: {driver}_{chip}_{name}  e.g. hal_c6_pulse, idf_c3_rainbow\n' "$0" >&2
    exit 2
fi

example="$1"
hal_dir="${2:-target/hal}"
idf_dir="${3:-target/idf}"

prefix=$(printf '%s' "$example" | cut -d_ -f1)
chip=$(printf '%s' "$example" | cut -d_ -f2)

# flash_or_save <mcu> <elf> <bootloader-or-empty>
# Flashes the ELF, or with SAVE_IMAGE set writes the merged image instead; both take the same
# bootloader, so the image is what a local flash would have put on the board.
flash_or_save() {
    local mcu="$1" elf="$2" bl="$3"
    local bl_args=()
    if [ -n "$bl" ]; then
        bl_args=(--bootloader "$bl")
    fi
    if [ -n "${SAVE_IMAGE:-}" ]; then
        printf 'Saving merged image of %s to %s (bootloader: %s)...\n' "$example" "$SAVE_IMAGE" "${bl:-espflash default}"
        espflash save-image --chip "$mcu" --merge ${bl_args[@]+"${bl_args[@]}"} --ignore-app-descriptor "$elf" "$SAVE_IMAGE"
    else
        printf 'Flashing %s (bootloader: %s)...\n' "$example" "${bl:-espflash default}"
        espflash flash ${bl_args[@]+"${bl_args[@]}"} --ignore-app-descriptor "$elf"
    fi
}

# Derive the package from the example prefix; the prefix alone identifies the crate.
case "$prefix" in
    hal) pkg="rustyfarian-esp-hal-ws2812" ;;
    idf) pkg="rustyfarian-esp-idf-ws2812" ;;
    *) printf 'Unknown driver prefix "%s" in example "%s". Supported: hal, idf\n' "$prefix" "$example" >&2; exit 1 ;;
esac

case "$prefix" in
    hal)
        case "$chip" in
            c3)    hal_target="riscv32imc-unknown-none-elf"  ; idf_target="riscv32imc-esp-espidf"  ; mcu="esp32c3"  ;;
            c6)    hal_target="riscv32imac-unknown-none-elf" ; idf_target="riscv32imac-esp-espidf" ; mcu="esp32c6"  ;;
            esp32) hal_target="xtensa-esp32-none-elf"        ; idf_target="xtensa-esp32-espidf"    ; mcu="esp32"    ;;
            s3)    hal_target="xtensa-esp32s3-none-elf"      ; idf_target="xtensa-esp32s3-espidf"  ; mcu="esp32s3"  ;;
            *) printf 'Unknown chip "%s" in example "%s". Supported: c3, c6, esp32, s3\n' "$chip" "$example" >&2; exit 1 ;;
        esac
        # Base features required by all HAL examples.
        #
        # esp-println is enabled per-chip, based on what current examples actually use:
        #   - C6:    every example today calls esp_println::println from its panic handler.
        #            If a future C6 example is silent, this rule will over-enable for it —
        #            convert to a per-example case below or drop esp-println for that example.
        #   - C3, esp32, s3: examples use a silent panic handler; esp-println is not needed,
        #            except the logging C3 examples (colors, frame_sweep, rainbow_comet, comet_under_load; per-example case below).
        #
        # Transport: the esp-println dep uses features = ["auto"] in Cargo.toml: USB-Serial-JTAG
        # when a host is attached to the chip's native USB port (C3, C6, S3), otherwise UART0, which
        # boards with a USB-UART bridge (CH340, CP210x) and the classic ESP32 use.
        case "$chip" in
            c6) hal_features="${mcu},unstable,pennant,rt,esp-println" ;;
            *)  hal_features="${mcu},unstable,pennant,rt" ;;
        esac
        # Append optional features required by specific examples.
        name=$(printf '%s' "$example" | cut -d_ -f3-)
        case "$name" in
            smart_leds) hal_features="${hal_features},smart-leds" ;;
            colors)     hal_features="${hal_features},esp-println" ;;   # bench fixture: logs every colour change, any chip
            frame_sweep_async|rainbow_comet_async|comet_under_load_async) hal_features="${hal_features},embassy,esp-println" ;;
            *_async)    hal_features="${hal_features},embassy" ;;
        esac
        printf 'Building %s for %s...\n' "$example" "$hal_target"
        "$SCRIPT_DIR/ensure-bootloader.sh" "$chip" "$hal_dir" "$idf_dir"
        # Determine whether this chip is Xtensa (requires +esp toolchain and GCC).
        case "$chip" in
            esp32|s3) xtensa=1 ;;
            *) xtensa=0 ;;
        esac
        if [ "$xtensa" = 1 ]; then
            # Xtensa requires +esp toolchain and xtensa-esp-elf GCC.
            # shellcheck source=./xtensa-toolchain.sh
            . "$SCRIPT_DIR/xtensa-toolchain.sh"
            setup_xtensa_toolchain
            cargo +esp build --release -Zbuild-std=core \
                --target "$hal_target" \
                --target-dir "$hal_dir" \
                --no-default-features \
                --features "$hal_features" \
                --example "$example" \
                -p "$pkg"
        else
            cargo build --release \
                --target "$hal_target" \
                --target-dir "$hal_dir" \
                --no-default-features \
                --features "$hal_features" \
                --example "$example" \
                -p "$pkg"
        fi
        bl=$(find_idf_bootloader "$idf_target" "$idf_dir")
        if [ -z "$bl" ]; then
            printf 'Error: HAL examples require the IDF-built bootloader; rebuild an IDF example to populate it: just build-example idf_%s_rainbow\n' "$chip" >&2
            exit 1
        fi
        flash_or_save "$mcu" "$hal_dir/$hal_target/release/examples/$example" "$bl"
        ;;
    idf)
        case "$chip" in
            c3)    idf_target="riscv32imc-esp-espidf"  ; mcu="esp32c3"  ;;
            c6)    idf_target="riscv32imac-esp-espidf" ; mcu="esp32c6"  ;;
            esp32) idf_target="xtensa-esp32-espidf"    ; mcu="esp32"    ;;
            s3)    idf_target="xtensa-esp32s3-espidf"  ; mcu="esp32s3"  ;;
            *) printf 'Unknown chip "%s" in IDF example "%s". Supported: c3, c6, esp32, s3\n' "$chip" "$example" >&2; exit 1 ;;
        esac
        # Optional cargo features this IDF example needs, keyed off its name.
        # The mapping lives in idf_example_features() (lib.sh) and must stay
        # aligned with the crate's Cargo.toml `[[example]]` required-features.
        idf_features=$(idf_example_features "$example")
        printf 'Building %s for %s...\n' "$example" "$idf_target"
        # $(idf_build_config_flag) is intentionally UNQUOTED — see lib.sh.
        if [ -n "$idf_features" ]; then
            MCU="$mcu" cargo +esp build \
                --target "$idf_target" \
                --target-dir "$idf_dir" \
                $(idf_build_config_flag) \
                --features "$idf_features" \
                --example "$example" \
                -p "$pkg"
        else
            MCU="$mcu" cargo +esp build \
                --target "$idf_target" \
                --target-dir "$idf_dir" \
                $(idf_build_config_flag) \
                --example "$example" \
                -p "$pkg"
        fi
        bl=$(find_idf_bootloader "$idf_target" "$idf_dir")
        if [ -z "$bl" ]; then
            printf 'Warning: built bootloader not found, using espflash default (may fail on page-size mismatch)\n' >&2
        fi
        flash_or_save "$mcu" "$idf_dir/$idf_target/debug/examples/$example" "$bl"
        ;;
esac
