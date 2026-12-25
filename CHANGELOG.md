# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- `ferriswheel`: `gamma8` and `gamma_rgb` gamma-correct an 8-bit channel or an `RGB8` with an exponent of 2.6, both `const fn`; `GAMMA_2_6` is the table behind them.
  - Requested by a downstream project, filed 2026-12-20: apps kept writing their own gamma table.
  - `GAMMA_2_6` has the shape `bunting::grid::apply_brightness_gamma` takes, next to `GAMMA_2_0`; the rustdoc says how the two differ in exponent and in brightness order.

### Fixed

- `rustyfarian-esp-idf-ws2812`: holds `libc` below 0.2.192 (`>=0.2.190, <0.2.192`); a fresh resolve otherwise picks 0.2.192, which has no `flock` for ESP-IDF and breaks the `esp-idf-sys` 0.39 build on every ESP-IDF target.
- `rustyfarian-esp-hal-ws2812`: holds `esp-rom-sys` at `=0.1.5`; a fresh resolve otherwise picks 0.1.6, which needs rustc 1.100 and breaks builds on the `esp` 1.97 toolchain.
  - Both holds ship in the published manifests: a firmware that itself requires `libc` 0.2.192 or newer, or `esp-rom-sys` 0.1.6, fails to resolve against these drivers until the holds are dropped.

## [0.10.0] - 2026-12-04

Wave: 2026-12

### Added

- CI: `cross-target-esp-idf.yml` links every ESP-IDF example on the ESP32-C3, C6, ESP32 and S3 via `just ci-idf <chip>`; green means "links under ESP-IDF v6.1", not "hardware-validated".
- bench: `just bench-submit <board> <example>` runs a check on a remote bench host; unattended, so never a full pass.
- bench: first full pass (`--unattended` and `--attended`) recorded in `bench/README.md`: `c3-mini1` (ESP32-C3-DevKitM-1) on 2026-11-14.

### Changed

- `rustyfarian-esp-idf-ws2812`: `esp-idf-hal` 0.47 → 0.48 (`esp-idf-sys` 0.39.0); a `links` crate, so a firmware must be on the same 0.48 line.
- A firmware on ESP-IDF v6.x must set `--cfg espidf_picolibc` in its rustflags: `esp-idf-sys` 0.39.0 fails without it under picolibc, the ESP-IDF default since v6.0.
- `rustyfarian-esp-hal-ws2812`: `esp-hal` 1.2.2 → 1.2.3, a patch with no RMT change; like the ESP-IDF driver, soak-tested unattended on a remote bench on four chips, LED output not observed.

### Removed

- `rustyfarian-avr-ws2812`: **Breaking:** `Ws2812Spi::write` and `Ws2812BitBang::write` (deprecated since 0.8.0); use `set_pixels_slice`; the `SmartLedsWrite::write` impls stay.
- `rustyfarian-esp-hal-ws2812`: **Breaking:** `Ws2812Rmt::set_pixels_slice_masked` (deprecated since 0.8.0); use `set_pixels_slice`, which masks long frames under the default `LongFramePolicy::CriticalSection`.
  - The removed method ignored the masked-time ceiling; `set_pixels_slice` returns `Error::FrameTooLong` and sends nothing above it (1 ms by default, about 32 LEDs), so raise or lift it with `with_max_nominal_masked_us` for longer strips.
  - A driver configured with `LongFramePolicy::Poll` or `Reject` loses its masked option; restore `CriticalSection` for the frames that need masking.
- `ferriswheel`: **Breaking:** the `smart-leds-compat` feature (deprecated since 0.8.0); enable `smart-leds-trait`.

### Fixed

- `rustyfarian-esp-idf-ws2812`: the `Error::Channel` hint for `ESP_ERR_INVALID_ARG` also appears with `CONFIG_RMT_TX_ISR_CACHE_SAFE` enabled, the setting that triggers the failure from ESP-IDF 5.5.

## [0.9.0] - 2026-11-08

The long-frame async release gate's logic-analyser capture was waived again for this release; its serial half passed on the ESP32-C3 and ESP32-C6, and the capture is a roadmap item.

### Added

- `bunting` gains `latch` helpers (`latch_deadline_us`, `remaining_us`, `latch_wait_us_from_ns`, `StallGuard`, `LatchWait`) and long-frame helpers (`LongFramePolicy`, `LongFrameAction`, `long_frame_action`, `masked_us`, `tx_timeout_us`, `clk_divider_for`, `PollBudget`, `DEFAULT_MAX_NOMINAL_MASKED_US`), all clock-free and host-tested (ADR 012).
- `bunting::checked_spi_frame_len` and `bunting::collect_truncated`, the shared SPI buffer-fit check and truncating collector.
- `rustyfarian-esp-hal-ws2812`: `hal_c6_frame_sweep_async` example, a port of the C3 frame sweep to the ESP32-C6 (GPIO18), so the long-frame release gate can run on the C6.
- `rustyfarian-esp-hal-ws2812`: `hal_c3_colors` example (`--features esp-println`), the bench's visual check: the whole 12-LED ring in one solid colour at a time (red, green, blue, white, off, 3 s each, forever), logging each change so `rustyfarian-bench` can pace one question per colour.
- `rustyfarian-esp-idf-ws2812`: `idf_c3_colors`, the ESP-IDF counterpart of `hal_c3_colors` with identical serial lines, so one bench scenario covers both tiers.
- `bench/`: a `rustyfarian-bench` definition with the same `pulse` and `rainbow` checks on S3, C3, C6, the ESP32-WROOM-32 and the Arduino Nano, plus `colors`, `comet` and `frame-sweep` on the C3; run with `just bench <board>` (e.g. `just bench s3`); `bench-list` and `bench-detect` recipes alongside.
- [ADR 012](docs/adr/012-shared-logic-ladder.md) records the shared-logic ladder and the retrofit above; the hardware run is the final hardware pass in `release-plan.md`.

### Changed

- `rustyfarian-esp-hal-ws2812`: the async pulse examples (`hal_c3_pulse_async`, `hal_c6_pulse_async`, `hal_esp32_pulse_async`, `hal_s3_pulse_async`) now run `PulseEffect` on the whole ring like their blocking twins, instead of pulsing the first LED through `AsyncStatusLed`, so one bench scenario covers both tiers.
- AVR example `bitbang_demo` now breathes blue on all 12 ring LEDs (it was red on 10), the same pulse as the ESP examples, so the AVR bench check reads like the others.
- `rustyfarian-esp-hal-ws2812`: the driver takes its long-frame decision, masking budget, refill timeout, clock divider and latch/stall arithmetic from `bunting`. `LongFramePolicy` and `DEFAULT_MAX_NOMINAL_MASKED_US` keep their paths through re-exports. The next-frame slot now holds microseconds as `Option<u64>` instead of an `Instant`, the clock read stays in the driver, and the polling loops keep their `#[esp_hal::ram]` placement and one clock read per 16 polls. Waveforms, timeouts and error variants are unchanged (ADR 012). Hardware-validated on 2026-11-07 on the release binaries: both frame sweeps passed their serial gate (ESP32-C3, ESP32-C6), and the bench passed on ESP32-C3, ESP32-C6, ESP32-S3 and ESP32-WROOM-32; the logic-analyser capture and the downstream Wi-Fi benches remain open (see the roadmap)
- `rustyfarian-esp-idf-ws2812`: the driver computes its latch wait with the shared `bunting::latch_wait_us_from_ns` (round-up and 280 µs cap preserved).
  No behaviour change.
- `rustyfarian-avr-ws2812`: both drivers use the shared `bunting` helpers for the SPI buffer-fit check and for collecting `write` input; behaviour and stack cost (768 bytes) unchanged. The bit-bang `write` path changed (collect only, before the critical section); it ran on an Arduino Nano on 2026-11-07 (`bitbang_demo`, `avr-nano-rainbow`). `SmartLedsWrite::write`'s collect path stays host-tested only, and the SPI backend's `spi_rainbow` still shows the white-ish output ADR 007 documents.

### Deprecated

- The aliases kept for the 0.8 cycle stay through 0.9 and are planned for removal in 0.10.0: `rustyfarian-avr-ws2812`'s `write`, `ferriswheel`'s `smart-leds-compat` feature and `rustyfarian-esp-hal-ws2812`'s `set_pixels_slice_masked`.

## [0.8.0] - 2026-11-03

The long-frame async release gate (logic-analyser capture of `hal_c3_frame_sweep_async`) was waived for this release; it is tracked in [`docs/features/archive/long-frame-hardware-validation-v1.md`](docs/features/archive/long-frame-hardware-validation-v1.md).

### Breaking changes

- `rustyfarian-esp-hal-ws2812`: `Error` is `#[non_exhaustive]`; add a wildcard arm to `match` expressions.
- `rustyfarian-esp-hal-ws2812`: the `async` feature no longer pulls in a runtime; enable `embassy` for Embassy and `esp-rtos`.
- `rustyfarian-esp-hal-ws2812`: blocking frames longer than one channel's RAM follow `LongFramePolicy` and are masked by default.
- `rustyfarian-esp-hal-ws2812`: `CriticalSection` frames above 1000 µs nominal (about 32 LEDs) return `FrameTooLong`; use `with_max_nominal_masked_us` or `Poll`.
- `rustyfarian-esp-hal-ws2812`: T0H is 300 ns instead of 400 ns.
- `rustyfarian-esp-hal-ws2812` and `rustyfarian-esp-idf-ws2812`: `set_pixels_slice(&[])` sends nothing and returns `Ok(())`.
- `rustyfarian-esp-idf-ws2812`: returns its own `Error` instead of `anyhow::Error`.
- `rustyfarian-esp-idf-ws2812`: the `WS2812RMT` alias is removed; use `Ws2812Rmt`.
- `rustyfarian-avr-ws2812`: `write` is renamed to `set_pixels_slice`; `write` stays as a deprecated alias.

### Added

- `bunting`: WS2812 timing constants `WS2812_T0H_NS` (300), `WS2812_T0L_NS` (800), `WS2812_T1H_NS` (700), `WS2812_T1L_NS` (600) and `WS2812_RESET_US` (280), `ns_to_ticks(ns, tick_ns) -> Option<u16>` (a `const fn` that refuses a width that is not a whole tick), and `rgb_to_grb_bytes(RGB8) -> [u8; 3]`. Both ESP drivers derive their pulse timings from these constants and re-export `WS2812_RESET_US`, so one crate owns the WS2812 numbers (see [ADR 011](docs/adr/011-cross-crate-driver-api-policy.md))
- `rustyfarian-esp-idf-ws2812`: typed `Error` (`#[non_exhaustive]`, `Copy`, `Eq`) with `ResolutionTooLow { hz }`, `Channel`, `Timing`, `Encoder` and `Transmit`, the last four carrying the `EspError` as `source()`; `EspError` is re-exported. `Display` names the failed stage, and with `CONFIG_RMT_ISR_IRAM_SAFE` enabled the `Channel` text still names that setting as the likely cause of `ESP_ERR_INVALID_ARG`
- `rustyfarian-avr-ws2812`: `set_pixel(RGB8)` and `set_pixels_slice(&[RGB8])` on both backends, the same vocabulary as the ESP drivers; `set_pixel` sends a one-LED frame and leaves the rest of the chain at its last latched colour. New opt-in `pennant` feature with `pennant::StatusLed` impls for `Ws2812Spi` (`Error = SpiError<SPI::Error>`) and `Ws2812BitBang` (`Error = BitBangError`), both driving the first LED; `pennant` is a workspace crate, so no external dependency is added. The `avr-none` check recipes now compile `smart-leds-trait` and `pennant` as well, so those paths are built for the real target in CI (see [ADR 011](docs/adr/011-cross-crate-driver-api-policy.md))
- `rustyfarian-esp-idf-ws2812`: example `idf_c3_pulse` (ESP32-C3, GPIO4, 12 LEDs), the ESP-IDF counterpart of `hal_c3_pulse`: same `PulseEffect` and 50 ms frame period, so the two differ only in the driver and its runtime
- `rustyfarian-esp-hal-ws2812`: example `hal_c3_comet_under_load_async` (`--features embassy,esp-println`): the 12-LED async comet under a 10 kHz timer interrupt and a CPU-hogging task, cycling four load modes and logging frame errors, send time, frame interval and the worst interrupt gap per second — quantifies what critical-section frames cost other interrupts (radio tests stay downstream)
- `rustyfarian-esp-hal-ws2812`: example `hal_c3_rainbow_comet_async` (`--features embassy,esp-println`): a continuous 12-LED async animation on an ESP32-C3 (GPIO4) that logs transmit errors, send-time min/mean/max and the longest frame interval once per second — the workload of an async LED clock, where every frame takes the critical-section path
- `rustyfarian-esp-hal-ws2812`: `esp32s3` chip feature (forwarded to esp-hal, `esp-bootloader-esp-idf`, optional `esp-rtos` and `esp-println`) mirroring the existing `esp32` feature. Compile-verified on `xtensa-esp32s3-none-elf` and hardware-validated on the CrowPanel 1.28" (2026-10-14); library code unchanged (no chip-specific configuration)
- `rustyfarian-esp-hal-ws2812` and `rustyfarian-esp-idf-ws2812`: new examples for ESP32-S3 (`hal_s3_pulse` blocking, `hal_s3_pulse_async` async with `--features embassy`, `idf_s3_rainbow`) using the Elecrow CrowPanel 1.28" rotary knob (5-LED onboard ring on GPIO48). `idf_s3_rainbow` also supplies the IDF v5.3.3 bootloader that `scripts/ensure-bootloader.sh` builds for `just run hal_s3_*`, the same pattern as C3/C6/ESP32. `hal_s3_pulse_async` pulses only the first LED, as `AsyncStatusLed` drives a single status LED
- Build tooling: `scripts/build-example.sh`, `run-example.sh`, `ensure-bootloader.sh` gained an `s3` chip arm (`xtensa-esp32s3-none-elf` / `xtensa-esp32s3-espidf`). Xtensa (`cargo +esp`, `-Zbuild-std=core`) now covers both `esp32` and `s3`. Corrected a stale comment: USB-Serial-JTAG was wrongly called "RISC-V only" (the S3 is Xtensa and has it; only the classic ESP32 lacks it)
- CI: `cross-target-xtensa.yml` now checks the ESP32-S3 alongside ESP32; `buildtargets: esp32,esp32s3` and a new cache key `...-1.97.0.0-esp32-esp32s3`
- `just check-hal-xtensa` now compile-checks the ESP32-S3 library and examples alongside ESP32
- `rustyfarian-esp-hal-ws2812`: `LongFramePolicy` enum (`CriticalSection` default, `Reject`, `Poll`) with `Ws2812Rmt::with_long_frame_policy` and `long_frame_policy` getter, selecting how the blocking and async drivers send frames longer than one RMT channel's RAM. `Poll` busy-polls the refill with interrupts live, bounded by the same timeout; it is not radio-safe and is meant for long strips on firmware without a radio (see [ADR 010](docs/adr/010-interchangeable-driver-semantics.md))
- `rustyfarian-esp-hal-ws2812`: `pub const WS2812_RESET_US: u32 = 280`, the minimum low time between frames that both drivers enforce (see the crate docs, "Frame spacing (latch)")
- `rustyfarian-esp-hal-ws2812`: `Ws2812Rmt::set_pixels_slice_masked` (blocking) runs the transmit and its refill polling inside `critical_section::with`, so interrupts cannot delay a long frame; about 0.36 ms of interrupts-off time for 12 LEDs. An earlier implementation (a critical section around an unbounded wait) was benched clean with Wi-Fi active on the ESP32-C3 downstream; the current bounded implementation awaits re-validation. Deprecated in the same release — see Deprecated below
- `rustyfarian-esp-hal-ws2812`: `tx_channel_config()` returns the RMT TX channel configuration the driver requires for an 80 MHz RMT source (`RMT_CLK_DIV`, idle output held low, no carrier), and `tx_channel_config_for(source)` derives the divider for the 10 MHz timing clock from any source rate passed to `Rmt::new`, returning `Error::RmtConfig` when no exact divider exists; and `Ws2812Rmt::from_channel_creator(creator, pin)` configures a channel and wraps it in one call, mapping esp-hal's `ConfigError` to `Error::RmtConfig`; consumers no longer copy the channel setup. Requested from the downstream `rustyfarian-rgb-clock` project
- `rustyfarian-esp-hal-ws2812`: `Error::ChannelLost`, returned by the blocking call that gives up its RMT channel after a failed drain and by every call after it, so consumers can tell a single failed frame (`Error::Transmit`) from a driver that must be rebuilt. Requested by the downstream `rustyfarian-rgb-clock` re-bench, whose `Poll` run could not tell the two apart
- `rustyfarian-esp-hal-ws2812`: `Error` implements `core::error::Error`, so `?` into `anyhow` or `&dyn Error` works the same with both ESP drivers
- `bunting`, `ferriswheel`, `pennant` and `rustyfarian-avr-ws2812`: `SpiEncodeError`, `EffectError`, `PulseEffectError`, `BitBangError` and `SpiError` implement `core::error::Error`, matching the esp-hal driver's `Error`. Effect errors now convert with `?` in `anyhow` code, so the ESP-IDF examples drop their `map_err` workarounds
- `rustyfarian-esp-idf-ws2812`: `pub const WS2812_RESET_US: u32 = 280`; the driver now waits for the remainder of that interval before a frame that follows the previous one too closely (busy-wait of at most 280 µs with `Ets::delay_us`), matching the esp-hal driver. The crate docs and README gain a "Long frames and radios" section: the RMT ISR refill tolerates task latency but is not hard real time. They warn against `CONFIG_RMT_ISR_IRAM_SAFE=y`, which makes `Ws2812Rmt::new` fail with `ESP_ERR_INVALID_ARG` because esp-idf-hal 0.47 registers a transmit-done callback that lives in flash; when the setting is on, an `ESP_ERR_INVALID_ARG` from the constructor names it as the likely cause. With the default, a downstream ESP32-C3 bench kept a 12-LED ring clean through an OTA download
- `rustyfarian-esp-hal-ws2812`: example `hal_c3_frame_sweep_async` (`--features embassy`), which cycles 1, 2, 3, 12 and 64-LED frames under each `LongFramePolicy` for logic-analyser capture. It covers back-to-back frames, including a 1-LED case, and a cancellation phase that drops an async transmit mid-frame
- `pennant`: `SimpleLed` now honours `Polarity` — a new `SimpleLed::with_polarity(Polarity)` builder (default `ActiveHigh`, so existing behaviour is unchanged) lets active-low LEDs, such as the blue LED on GPIO8 of the ESP32-C3 SuperMini, light when the colour exceeds the threshold; `SimpleLed::new` and `SimpleLed::with_threshold` keep their signatures, and the `Polarity` enum moves to a private `polarity` module while remaining exported as `pennant::Polarity`

### Changed

- `rustyfarian-avr-ws2812`: **Breaking:** `Ws2812Spi::write` and `Ws2812BitBang::write` are renamed to `set_pixels_slice`; `write` stays for the 0.8 cycle as a deprecated alias that forwards to the new name, so existing code compiles with a warning (see Deprecated). The `SmartLedsWrite` impls forward to `set_pixels_slice`
- `pennant`: `PulseEffect::update` takes `impl Into<RGB8>` instead of a `(u8, u8, u8)` tuple, so callers pass an `RGB8` directly; tuples still convert through `rgb`'s `From<(R, R, R)>`, and existing calls such as `update((0, 0, 255))` compile unchanged
- `rustyfarian-esp-idf-ws2812`: **Breaking:** the driver returns its own `Error` instead of `anyhow::Error` from `new`, `new_with_channel_config`, `set_pixel`, `set_pixels_slice`, `pennant::StatusLed::set_color` and `SmartLedsWrite::write`. `?` into `anyhow` and `.context()` keep working because `Error` implements `core::error::Error + Send + Sync`; code that names `anyhow::Error` as the driver's error type must change. `anyhow` is now a dev-dependency of the crate, used by its examples only
- `rustyfarian-esp-hal-ws2812`: **Breaking (behaviour):** the `0` bit's high time (T0H) is now 300 ns (3 RMT ticks) instead of 400 ns, taken from `bunting::WS2812_T0H_NS`; T0L, T1H and T1L are unchanged at 800, 700 and 600 ns. 300 ns sits inside every WS2812 datasheet window found on 2026-11-03, including the WS2812B-V5 limit of 380 ns that 400 ns exceeded, and it matches what the ESP-IDF driver already emitted. Every earlier esp-hal hardware sign-off refers to the 400 ns binaries; the 300 ns binaries were confirmed on 2026-11-03 on an ESP32-C3 (12 LEDs, GPIO4), an ESP32-C6 (12 LEDs, GPIO18), an ESP32-S3 CrowPanel (5 LEDs, GPIO48) and a classic ESP32-WROOM-32 (12 LEDs, GPIO4). The worst-case figures (1.3 µs per code, 0.36 ms for 12 LEDs) are unchanged
- `rustyfarian-esp-idf-ws2812`: the crate docs now state the emitted timings, 300/800/700/600 ns at the 10 MHz resolution. The code asked for a 350 ns T0H, but esp-idf-hal 0.47 truncates to whole ticks, so the waveform was 300 ns all along and does not change
- Build tooling: `just build-example <example>` and `just run-example <example>` take only the example name and infer the crate from the `hal_`/`idf_` prefix, as `just flash` and `just run` already did; `scripts/build-example.sh` and `run-example.sh` drop the crate alias argument. The avr-none check recipes (`check-avr-target`, `check-avr-target-bitbang`) and the host all-features recipes now compile the `smart-leds-trait` and `pennant` features of the AVR crate
- `ferriswheel`: the optional `smart-leds-trait` dependency is now enabled by a feature of the same name, following the rule that a feature is named after the dependency it enables ([ADR 011](docs/adr/011-cross-crate-driver-api-policy.md)); `smart-leds-compat` stays as an alias for the 0.8 cycle (see Deprecated). The justfile recipe is `check-ferriswheel-smart-leds-trait` and checks both names
- `rustyfarian-esp-hal-ws2812`: the four `hal_*_pulse_async` examples send one clearing frame for the whole ring before pulsing the first LED. `AsyncStatusLed` drives a single LED, so without the clear the other LEDs kept whatever the previous firmware had latched (seen on the ESP32-S3 CrowPanel after `hal_s3_pulse`, 2026-11-03)
- Build tooling: the persistent IDF `build.build-dir` split is hardware-validated — `idf_c3_rainbow` booted on an ESP32-C3 (2026-11-02) with the bootloader resolved from the cache and the running ELF's SHA-256 matching the build. This closes the flash gate recorded as outstanding in 0.7.0
- `rustyfarian-esp-hal-ws2812`: **Breaking (behaviour):** the blocking driver now follows `LongFramePolicy` too. `set_pixels_slice` and `SmartLedsWrite::write` send frames longer than one channel's RAM with interrupts masked by default (about 0.36 ms for 12 LEDs, 1.9 ms for 64), matching the async driver; frames that fit in channel RAM, including `set_pixel`, are unchanged. The refill polling of long blocking frames (and `set_pixels_slice_masked`) is now bounded by the same timeout as the async path (about 2 µs per pulse code plus 1 ms), which bounds the interrupts-off window: on timeout the driver leaves the critical section and keeps polling with interrupts live for a second timeout. If the frame ends (likely garbled), it returns `Error::Transmit` with the channel kept; if it does not, the transaction is dropped, which stops the channel, and the driver has no channel left, and that call and every later one return the new `Error::ChannelLost` (plain `Error::Transmit` always means the frame failed but the driver is still usable); rebuilding it needs an `Rmt` created from `peripherals.RMT.reborrow()` (and a reborrowed pin), otherwise only a reset recovers. The call is therefore bounded, except on a classic ESP32 whose RMT never reaches its end marker, where esp-hal's stop spins. **Breaking:** `CriticalSection` frames whose estimated masked time (1.3 µs per pulse code) exceeds `DEFAULT_MAX_NOMINAL_MASKED_US` (1000 µs, 32 LEDs; the ceiling limits this nominal estimate, not the actual interrupts-off time, which a stalled refill can stretch to the timeout) now return `Error::FrameTooLong` in both modes instead of masking interrupts for longer; raise or lift the ceiling with `with_max_nominal_masked_us`, or choose `Poll`. A downstream re-bench of commit `f53c5e8` (ESP32-C3, 12 LEDs, Wi-Fi active, built without `ESP_HAL_CONFIG_PLACE_RMT_DRIVER_IN_RAM`) rendered default `set_pixels_slice`, `SmartLedsWrite::write` and `set_pixels_slice_masked` clean with no driver errors; `Poll` garbled as documented, and the ceiling refused frames with `FrameTooLong`. A second downstream run at `c85a61a` with per-second logging found `Poll` under Wi-Fi keeps its channel (23 `Transmit`, 0 `ChannelLost` in 8,419 frames) and the default path still clean. Async, other chips, longer strips, a waveform capture and the drop/rebuild path are not yet validated. `set_pixels_slice_masked` keeps masking every frame regardless of length and policy, and is not capped. Long non-radio strips that cannot afford the masked window choose `LongFramePolicy::Poll`. Requested from the downstream `rustyfarian-rgb-clock` project, which runs the same clock on both ESP drivers. See [ADR 010](docs/adr/010-interchangeable-driver-semantics.md) and [`docs/features/archive/driver-interchangeability-v1.md`](docs/features/archive/driver-interchangeability-v1.md)
- `rustyfarian-esp-hal-ws2812`: the optional `esp-println` feature now uses esp-println's `auto` transport instead of `jtag-serial`. Output goes to the native USB-Serial-JTAG port when a host is attached there, otherwise to UART0, so boards whose USB socket is a USB-UART bridge (CH340, CP210x) and the classic ESP32 now show `println!` output
- `rustyfarian-esp-hal-ws2812`: **Breaking:** split the `async` feature in two. `async` now gates only the `Ws2812Rmt<'d, Async, N>` impl blocks and pulls in no runtime (only `critical-section`, already in esp-hal's graph); the new `embassy` feature implies `async` and pulls in `esp-rtos`, `embassy-time`, `embassy-executor` and `embassy-sync`. All six `*_async` examples and the `build-example` / `run-example` scripts switched to `--features embassy`. Consumers who relied on `async` to pull in the runtime must add `embassy`; consumers on another executor keep `async` and drop the runtime graph. Requested from the downstream `rustyfarian-peripherals` project, which uses the same split. See [`docs/features/archive/esp-hal-async-feature-split-v1.md`](docs/features/archive/esp-hal-async-feature-split-v1.md) and the ADR 008 update
- `rustyfarian-esp-hal-ws2812`: **Breaking:** `Error` is now `#[non_exhaustive]` and gains `FrameTooLong`, returned by the async driver under `LongFramePolicy::Reject`. Downstream `match` expressions need a wildcard arm
- `rustyfarian-esp-hal-ws2812`: both drivers now enforce the 280 µs latch between frames (`set_pixel`, `set_pixels_slice`, `SmartLedsWrite::write`). Short async frames (fit in channel RAM) carry the latch in the signal, so they complete about 280 µs later and use no CPU wait. Long frames on the critical-section path and blocking frames busy-wait only when frames come faster than 280 µs, in the caller's interrupt state. The wait needs esp-hal's `rt` feature; without it the wait gives up after about 1000 unchanged timer reads. A cancelled async transmit also schedules the latch wait for the next frame
- `rustyfarian-esp-hal-ws2812`: `critical-section` is a regular dependency instead of one enabled by `async`, so the crate always carries it; the masked paths need its implementation from esp-hal's `rt` feature
- `rustyfarian-esp-hal-ws2812`: the long-frame polling loop is placed in RAM with `#[esp_hal::ram]`, and it reads the clock every 16 polls instead of every poll, so a timeout overshoots by a few microseconds at most; the long-frame path is otherwise unchanged
- `rustyfarian-esp-hal-ws2812` and `rustyfarian-esp-idf-ws2812`: **Breaking (behaviour):** `set_pixels_slice(&[])` now sends nothing and returns `Ok(())`, matching `SmartLedsWrite::write` with an empty iterator; previously it transmitted a bare end marker, which latches no data and is indistinguishable from silence on the strip. The deprecated `set_pixels_slice_masked` aligns the same way
- `rustyfarian-esp-hal-ws2812`: the examples build their driver with `Ws2812Rmt::from_channel_creator` instead of copying the RMT channel configuration; `hal_c6_rainbow_comet` keeps the two-step `tx_channel_config()` form. The channel settings are unchanged

### Deprecated

- `rustyfarian-avr-ws2812`: `Ws2812Spi::write` and `Ws2812BitBang::write` are deprecated since 0.8.0 in favour of `set_pixels_slice`; removal is a later decision
- `ferriswheel`: the `smart-leds-compat` feature is an alias of `smart-leds-trait` and will be removed in a later minor; enable `smart-leds-trait` instead
- `rustyfarian-esp-hal-ws2812`: `Ws2812Rmt::set_pixels_slice_masked` is deprecated since 0.8.0. With the default `LongFramePolicy::CriticalSection`, `set_pixels_slice` masks long frames the same way, and frames that fit in channel RAM need no refill and so no masking. Call `set_pixels_slice` instead; if a long strip hits the masked-time ceiling, raise or lift it with `with_max_nominal_masked_us`, or choose `LongFramePolicy::Poll`. The method stays functional and uncapped for the 0.8 cycle; removal is a later decision

### Removed

- Build tooling: the seven `build-example-*` chip aliases (`-c3`, `-c6`, `-esp32`, `-esp32-hal`, `-s3-hal`, `-esp32-rgb`, `-esp32-rgb-pulse`); the example name is the shortcut, `just build-example hal_c3_pulse`. Their mixed naming (`-esp32` meant ESP-IDF, `-c3` meant esp-hal) was the open roadmap item on alias coverage, now closed by ADR 011
- `rustyfarian-esp-idf-ws2812`: **Breaking:** the `WS2812RMT` type alias, deprecated since 0.6.0 and announced for removal in 0.7.0; use `Ws2812Rmt`

### Fixed

- Documentation: the README example table listed `idf_esp32_rainbow` for an Adafruit Feather ESP32 V2 on GPIO0 with a GPIO2 power enable; the example targets an ESP32-WROOM-32 with the ring on GPIO4, like the two `hal_esp32_pulse*` examples, and the Xtensa toolchain note no longer names the Feather
- `rustyfarian-avr-ws2812`: `Ws2812Spi::set_pixels_slice` (formerly `write`) now returns `SpiError::Encode(BufferTooSmall)` when `N` is below `spi_buffer_size(colors.len())`, as its docs always stated; previously a buffer short of the 80 reset bytes sent a truncated reset tail, and `N < 12` panicked on a slice index
- `rustyfarian-esp-idf-ws2812`: `Ws2812Rmt::new()` sizes the RMT memory block from the chip's `SOC_RMT_MEM_WORDS_PER_CHANNEL` (48 on ESP32-C3, C6, S3 and H2; 64 on ESP32 and S2) instead of a fixed 48. ESP-IDF v5.3.3 rejects a block smaller than the chip's (`rmt_tx.c`, "mem_block_symbols must be even and at least 64"), so `new()` could not create a channel on a classic ESP32 or S2, and `idf_esp32_rainbow` could never have started; `new_with_channel_config` stays for other tuning. Both block sizes ran on 2026-11-03: 48 words on an ESP32-C3 and an ESP32-S3, 64 words on a classic ESP32-WROOM-32 rev v3.1, where `idf_esp32_rainbow` rendered for the first time; no S2 board was flashed
- `rustyfarian-esp-hal-ws2812`: a blocking transmit that esp-hal refuses to start no longer leaves the driver without a channel. esp-hal 1.2.2 hands the channel back with the error, and the driver now keeps it, so later frames can still be sent
- Documentation: the usage snippets in `README.md` and the `pennant`, `rustyfarian-esp-hal-ws2812` and `rustyfarian-avr-ws2812` READMEs still pinned `"0.6"` a month after the 0.7.0 release, so copy-paste users resolved the previous release (`^0.6` never matches 0.7.0). Bumped to `"0.7"` and added the snippets, the root `[workspace.dependencies]` pins and the AVR example lockfile to the Version Bump checklist in `release-plan.md`
- CI: `just deny` failed on RUSTSEC-2024-0449 (`unsafe-libyaml` unmaintained), reached via `serde_yaml` <- `esp-config 0.8.0`. The advisory is now ignored in `deny.toml` with rationale: `serde_yaml` is enabled only by `esp-config`'s `build` feature, which `esp-hal` and `esp-bootloader-esp-idf` request solely as a build-dependency, so the parser runs in host build scripts and never reaches firmware. No upstream fix exists yet (`esp-config 0.8.0` is the latest release)
- CI: `cross-target-avr-upstream` no longer deletes `Cargo.lock` before building against upstream `avr-hal`. Deleting it re-resolved every transitive registry dependency, so the job reported unrelated crate churn as upstream breakage — it had been red since 2026-09-07 because `encoding_rs 0.8.40` (reached via `yaml-rust2`) calls `slice::as_chunks`, stabilised in Rust 1.88.0 on 2025-06-26 and therefore still unstable on the pinned `nightly-2025-04-27`, while `avr-hal` itself was fine throughout. Dropping the `rev` pin alone is enough to re-resolve the three avr-hal git packages against the branch tip; registry dependencies now stay at their locked versions, so a failure means upstream `avr-hal` genuinely moved
- `rustyfarian-esp-hal-ws2812`: async `set_pixels_slice` frames longer than one RMT channel's RAM (more than 1 LED on ESP32-C3, ESP32-C6 and ESP32-S3, more than 2 LEDs on ESP32) now have executor latency removed from their refill path, which had shifted the picture when the executor was late. The default `LongFramePolicy::CriticalSection` busy-polls such frames with interrupts masked; it does not guarantee the waveform, because flash-cache misses, flash stalls on the other core and high-priority Xtensa interrupt levels can still delay a refill. The blocking driver follows the same policy (see Changed). A downstream bench (ESP32-C3, 12 LEDs) saw `CriticalSection` frames garble only with Wi-Fi active, and clean frames once the firmware was built with `ESP_HAL_CONFIG_PLACE_RMT_DRIVER_IN_RAM=true`; the crate cannot detect that setting, so radio firmware must enable it. The cost is about 0.36 ms of interrupts-off time for 12 LEDs and 1.9 ms for 64, which can disturb Wi-Fi, ESP-NOW and UART on long strips, and the executor does not run other tasks during such a frame. The timeout (about 2 µs per pulse code plus 1 ms) bounds that time on every chip, including the classic ESP32, where the cleanup of an unfinished transmit spins until the end marker and now runs after the critical section. Adds `critical-section` as a regular dependency; firmware needs esp-hal's `rt` feature (or another implementation) to link. Hardware waveform validation is still pending. Requested from the downstream `rustyfarian-rgb-clock` project (12 LEDs, ESP32-C3) and a second downstream project (64 LEDs, ESP-NOW). See [`docs/features/archive/esp-hal-async-long-frame-refill-v1.md`](docs/features/archive/esp-hal-async-long-frame-refill-v1.md)

## [0.7.0] - 2026-09-25

### Added

- `pennant`: `RgbGpioLed` adapter (behind the `hal` feature) that drives a discrete, non-WS2812 RGB LED over three separate `embedded-hal` 1.0 `OutputPin`s, switching each channel on/off from an `RGB8` colour via a per-channel brightness threshold (eight on/off colours, not analog colour mixing); a new `Polarity` enum selects common-anode (`ActiveLow`) or common-cathode (`ActiveHigh`, default) wiring, covering boards like the Cheap Yellow Display (ESP32-2432S028R) whose onboard RGB LED is active-low on GPIO 4/16/17
- `pennant`: `channel_on(value, threshold)` — pure per-channel threshold helper (strict greater-than) alongside the existing `exceeds_threshold`
- `pennant`: `RgbPwmLed` adapter (behind the `hal` feature) — drives a discrete, non-WS2812 RGB LED over three `embedded-hal` 1.0 `SetDutyCycle` PWM channels, mapping each `RGB8` component onto a duty-cycle fraction for **smooth analog colour mixing** (true brightness control, unlike `RgbGpioLed`'s eight on/off colours); shares the `Polarity` flag with `RgbGpioLed` for common-anode (`ActiveLow`) / common-cathode (`ActiveHigh`, default) wiring
- `rustyfarian-esp-idf-ws2812`: two discrete-RGB-LED examples, both using the Cheap Yellow Display's RGB GPIO numbers 4/16/17 and defaulting to an external common-cathode LED (`ActiveHigh` — set `ActiveLow` for the CYD's common-anode onboard LED). `idf_esp32_rgb_cycle` drives `pennant`'s `RgbGpioLed`, cycling the eight on/off colours for on-hardware verification (`just build-example-esp32-rgb`, `just run idf_esp32_rgb_cycle`, example-only `rgb-gpio` feature); `idf_esp32_rgb_pulse` fades the LED in and out with `PulseEffect` via `RgbPwmLed` over three ESP-IDF LEDC PWM channels, so the effect renders as a smooth brightness fade rather than a blink (`just build-example-esp32-rgb-pulse`, `just run idf_esp32_rgb_pulse`, example-only `rgb-pwm` feature). Both features pull in `pennant/hal`
- Build tooling: persistent Cargo `build.build-dir` split for IDF builds (adopted; see [`docs/features/archive/separate-build-environments-v1.1.md`](docs/features/archive/separate-build-environments-v1.1.md)) — the bulky `esp-idf-sys` CMake tree relocates to `~/Library/Caches/rustyfarian-cargo-build/<workspace-hash>` while IDF final artifacts stay on the RAM disk. Resolved by `scripts/idf-build-dir.sh` and threaded through every IDF recipe. Override the cache location with `RUSTYFARIAN_IDF_BUILD_DIR`. Hardware-flash confirmation is still outstanding
- Build tooling: `just clean-idf-cache` removes the relocated persistent IDF build cache, and `just idf-build-dir-info` prints the resolved build-dir / `--config` flag / glob and whether the cache is materialised
- Build tooling: `just clean-idf-stale` — removes superseded `esp-idf-sys-*` build directories while keeping the newest per target, fixing the `multiple IDF-built bootloaders found` flash error without the full rebuild that `clean-idf-cache` forces. A dependency bump rehashes `esp-idf-sys` for every IDF target at once but each target only grows a second directory when next built, so the error recurs per architecture; this recipe sweeps them all
- CI: cross-target workflows gating all three embedded targets, which previously had **no** CI coverage at all — `cross-target-riscv.yml` (ESP32-C6 `riscv32imac` via `just check-hal`, plus ESP32-C3 `riscv32imc` via the new `just check-hal-c3`), `cross-target-avr.yml` (`just check-avr-target` / `check-avr-target-bitbang`, plus `just build-avr-example-all-bins` — the driver crate is lib-only, so only the example binaries exercise the AVR linker and `-C target-cpu=atmega328p`), and `cross-target-xtensa.yml` (`just check-hal-xtensa` on the Xtensa Rust toolchain, pinned to 1.97.0.0 and cached). Each is path-filtered to its own crates so the expensive Xtensa install stays off unrelated PRs; all three call existing `just` recipes so CI and local runs stay identical. See [`docs/features/archive/cross-target-ci-v1.md`](docs/features/archive/cross-target-ci-v1.md)
- CI: `cross-target-avr-upstream.yml` — a weekly (and manually dispatchable) job that drops the `arduino-hal` pin and builds the AVR example against upstream `avr-hal` main, via the new `just build-avr-example-upstream`. Pinning made PR builds reproducible but would have hidden upstream breakage, which the AVR gate exists partly to catch; this restores that signal without sacrificing reproducibility. A failure here means upstream moved, not that this repo is broken
- `examples/avr-nano-rainbow`: `arduino-hal` is now pinned to `rev = "e5c8f37fe484…"` and the package's `Cargo.lock` is committed (via a `.gitignore` negation), making the AVR CI job reproducible. `avr-hal` publishes nothing to crates.io and ships no tags or releases, so a commit SHA is the only available ref — and it is the same SHA the official `avr-hal-template` pins, so the previous bare `git = …` dependency was a deviation from upstream's own documented practice. `just build-avr-example-all-bins` now passes `--locked` so CI fails loudly if the manifest and lockfile drift apart
- `justfile`: `check-hal-c3` — checks the esp-hal driver on the ESP32-C3 target (`riscv32imc`, no atomics), including its examples. `check-hal` covers the C6/`riscv32imac` default-feature configuration, so the C3 build had no equivalent check
- `rustyfarian-esp-hal-ws2812`: `hal_c6_onboard_pulse` example — pulses the onboard SK68XXMINI LED on **GPIO8** of an ESP32-C6-DevKitC-1, requiring no external wiring. Exists as a standing regression guard: GPIO8 has a documented history of hanging in `txn.wait()` on the first transmit (fixed upstream in `esp-hal 1.1.0` with no workaround on our side), and every other `hal_c6_*` example targets GPIO18, so the pin had no coverage. Build with `just build-example hal-ws2812 hal_c6_onboard_pulse`, flash with `just flash hal_c6_onboard_pulse`

### Changed

- `rustyfarian-esp-hal-ws2812`: bumped the pinned `esp-hal` from `=1.1.0` to `=1.1.2` — patch-level only. Upstream guarantees no breaking changes within a patch series, and the companion crates (`esp-rtos`, `esp-println`, `esp-bootloader-esp-idf`) and Embassy pins are unchanged, so this is an isolated bump rather than a coordinated release wave
- `rustyfarian-esp-hal-ws2812`: `esp-hal 1.1.1` includes an RMT fix ("pulse length now supports maximum values on both phases") in the peripheral this driver uses. Our timing constants (`T0H=4, T0L=8, T1H=7, T1L=6` ticks) sit far below the affected range, and no behaviour change was observed
- `rustyfarian-esp-hal-ws2812`: the bump is hardware-validated on an ESP32-C6 across the blocking, async, Embassy multi-task, `smart-leds` and GPIO8 onboard paths, and on an ESP32-C3 via `hal_c3_pulse` — the latter closing a hardware-validation gap open since 2026-04-29. ESP32-WROOM-32 (Xtensa) remains compile-verified only. See [`docs/features/archive/esp-hal-stack-upgrade-august-2026-v1.md`](docs/features/archive/esp-hal-stack-upgrade-august-2026-v1.md)
- `rustyfarian-esp-hal-ws2812`: coordinated bump of the exact-pinned bare-metal stack — `esp-hal` `=1.1.2` → `=1.2.2`, `esp-rtos` `=0.3.0` → `=0.4.0`, `esp-bootloader-esp-idf` `=0.5.0` → `=0.6.0`, `esp-println` `=0.17.0` → `=0.18.0`. The Embassy pins (`embassy-executor 0.10.0`, `embassy-sync 0.8.0`, `embassy-time 0.5.1`) are unchanged; `esp-rtos 0.4` still requires the first two and does not depend on `embassy-time` at all. The payload is in `esp-rtos 0.4.0`: a potential RISC-V crash fix (#5641) and task-stack lifetime fixes (#6032, #6027). `esp-hal 1.2.x` changes nothing on the RMT/GPIO path this driver uses. Compile-verified on ESP32-C6, ESP32-C3 and Xtensa ESP32, and **hardware-validated on 2026-09-24** across the blocking, async, Embassy multi-task, `smart-leds` and GPIO8 onboard paths on an ESP32-C6, plus blocking and async on an ESP32-C3; ESP32-WROOM-32 (Xtensa) remains compile-verified only — see [`docs/features/archive/esp-hal-stack-upgrade-september-2026-v1.md`](docs/features/archive/esp-hal-stack-upgrade-september-2026-v1.md)
- `rustyfarian-esp-hal-ws2812`: all five async examples (`hal_c3_pulse_async`, `hal_c6_pulse_async`, `hal_c6_rainbow_comet_async`, `hal_c6_multitask_async`, `hal_esp32_pulse_async`) migrated to `esp_rtos::start(timg0.timer0, peripherals.FROM_CPU_INTR0)`. `esp-hal 1.2.0` removed `SoftwareInterruptControl` and the `SW_INTERRUPT` singleton (#6142); the call is now identical on RISC-V and Xtensa, so the Xtensa example's one-argument form and its explanatory comment are gone
- MSRV: `rustyfarian-esp-hal-ws2812` and `rustyfarian-esp-idf-ws2812` now declare `rust-version = "1.95"` (required by `esp-hal 1.2` / `esp-rtos 0.4`; the IDF crate follows by policy). The workspace floor stays at `1.88` for `bunting`, `pennant`, `ferriswheel` and `rustyfarian-avr-ws2812`: the AVR driver builds on the pinned `nightly-2025-04-27` (matching upstream `avr-hal`), which reports 1.88, and Cargo refuses any package in the graph — path dependencies such as `bunting` included — whose `rust-version` exceeds the active toolchain. A workspace-wide 1.95 was tried and failed `just check-avr-target` on exactly that error. README, `AGENTS.md` and the AVR crate README document the split
- `deny.toml`: RUSTSEC-2024-0436 (`paste`) rationale re-cited to `esp-hal 1.2.2`, which still declares `paste` as a direct dependency; the suppression itself is unchanged
- `docs/esp-hal-version-matrix.md`: new "Current State" section for the September 2026 wave; the 1.1.2 section moves to historical
- `rustyfarian-esp-idf-ws2812`: bumped `esp-idf-hal` from `0.46` to `0.47` (resolves `esp-idf-hal 0.47.0` / `esp-idf-sys 0.38.1`; 0.38.0 is yanked upstream). Relevant upstream fixes: `PinDriver` now routes the pad to the GPIO function before setting its direction (#585), the path used by the discrete-RGB examples on CYD GPIO 4/16/17; async SPI hangs on multi-core chips; basic ESP-IDF 6.0 compatibility. MSRV of the IDF stack is unchanged at 1.82. **The `send_and_wait` workaround remains required**: 0.47.0's `EncoderWrapper` still panics on bitwise-OR'd `rmt_encode_state_t` flags, and no async RMT transmit was added (only an async `wait_for_progress`). `esp-idf-sys 0.38` adds a build-time `libc` symbol-compatibility check; the workspace's locked `libc` passed it
- `rustyfarian-esp-idf-ws2812`: bumped the pinned `embuild` build-dependency from `=0.33.1` to `=0.33.5` in two patch steps (`=0.33.3` on 2026-08-12, `=0.33.5` on 2026-09-21; build-time only, no runtime footprint). 0.33.4 restores `cargo::workspace_dir` detection under the build-script output layout introduced by Cargo 1.100 nightlies; 0.33.5 adds the optional `elfsize` firmware-size reporting, unused here. 0.33.5 is also the floor required by `esp-idf-hal 0.47`
- CI: bumped the three actions still running on the deprecated Node 20 runtime — `actions/checkout` `v4` → `v5`, `extractions/setup-just` `v2` → `v4`, and `actions/cache` `v4` → `v6` (the last used only by the Xtensa toolchain cache). GitHub removed Node 20 from its runners on 2026-09-23 and had been force-running these on Node 24; all three target tags declare `runs.using: node24`, verified against each action's `action.yml`. `setup-just` v4 is now a composite action delegating to `extractions/setup-crate` pinned by commit SHA, with the `just-version` / `github-token` input surface unchanged — and no workflow here sets either. `Swatinem/rust-cache@v2`, `taiki-e/install-action@v2`, `dtolnay/rust-toolchain` and `esp-rs/xtensa-toolchain@v1.7.0` needed no change: the first already resolves to a node24 build on its floating `v2` tag, and the other three are composite actions the deprecation never applied to
- `justfile`: `check-hal-xtensa` now enables `pennant` in both invocations, mirroring the crate's `default = ["esp32c6", "unstable", "pennant"]` feature set. It previously checked `esp32,unstable` only, so the `pennant` `StatusLed` / `AsyncStatusLed` impls were never compiled for the Xtensa target — a gap that started to matter once the recipe became a CI gate. Verified clean on `xtensa-esp32-none-elf`
- `just clippy-all` now excludes `rustyfarian-avr-ws2812` from the ESP-IDF-target lint run, consistent with `build-all` and `check-all`; the AVR crate is still linted on the host target via `just clippy`
- Build tooling: `just clean-idf` now also sweeps the relocated `esp-idf-sys` tree in the persistent build cache (keeping the legacy in-target-dir sweep for pre-split builds); `just doctor` reports the IDF build-dir and whether this workspace's sharded cache has been materialised
- Build tooling: `justfile` recipe descriptions trimmed so `just --list` renders one scannable line per recipe — widest row 286 → 99 columns, and no row now exceeds 100 (63% did before). All 72 recipes remain documented; none were renamed or removed. `just` renders only the *last* comment line above a recipe, so the full detail stays in the file for whoever edits it

## [0.6.0] - 2026-05-20

### Added

- **First crates.io publication** of `rustyfarian-avr-ws2812`, `rustyfarian-esp-idf-ws2812`, and `rustyfarian-esp-hal-ws2812` — all three driver crates are now available on crates.io alongside the pure-logic trio (`bunting`, `pennant`, `ferriswheel`)
- `rustyfarian-esp-idf-ws2812`: `Ws2812Rmt::new_with_channel_config(led, TxChannelConfig)` — new constructor for callers who need to override RMT channel parameters (memory block size, DMA mode, etc.) for ESP32 variants beyond C3/C6
- `rustyfarian-esp-hal-ws2812`: confirmed Xtensa ESP32 / WROOM-32 target (`xtensa-esp32-none-elf`) compiles clean under `esp-hal 1.1.0` with the `esp` toolchain (Xtensa Rust 1.95.0.0); `just check-hal-xtensa` added to the justfile for ongoing CI coverage

### Changed

- `rustyfarian-esp-idf-ws2812`: renamed `WS2812RMT` to `Ws2812Rmt` (RFC 0430 UpperCamelCase, consistent with `rustyfarian-esp-hal-ws2812`); `WS2812RMT` remains as a `#[deprecated(since = "0.6.0")]` type alias and will be removed in 0.7.0
- `rustyfarian-esp-idf-ws2812`: `Ws2812Rmt::new()` now documents that its default `memory_block_symbols: 48` is specific to ESP32-C3/C6 (48-symbol blocks, only 2 TX channels); delegates to `new_with_channel_config` internally

## [0.5.0] - 2026-05-06

### Added

- `ws2812-pure`: `grid` module with `GridBuffer` (`fill`, `set_pixel`, `set_brightness`, `as_slice`), `GridLayout` (`RowMajor`, `ColumnMajorBottomUp`), `GAMMA_2_0` LUT, and `apply_brightness_gamma` helper for rectangular LED matrices, extracted from downstream LED-matrix firmware
- `rustyfarian-avr-ws2812` — WS2812 LED driver for AVR/ATmega328P using SPI prerendered encoding via `embedded-hal 1.0` `SpiBus`
- `rustyfarian-avr-ws2812`: `Ws2812BitBang<P, PORT_ADDR, PIN_BIT>` — cycle-counted inline-`asm!` bit-bang backend (feature `bitbang`), the recommended default per [ADR 007](docs/adr/007-avr-ws2812-driver-strategy.md). Const-generic over port-register address and pin bit; supports any pin on PORTB / PORTC / PORTD on ATmega328P at 16 MHz; wraps the asm loop in `avr_device::interrupt::free` internally
- `rustyfarian-avr-ws2812`: `smart_leds_trait::SmartLedsWrite` impl for both `Ws2812Spi` and `Ws2812BitBang` (feature `smart-leds-trait`) — matches the sister ESP drivers for ecosystem parity
- `examples/avr-nano-rainbow/src/bin/bitbang_demo.rs` — production bit-bang demo using `Ws2812BitBang` with `ferriswheel::PulseEffect`. Companion `just flash-avr-bitbang-demo` recipe
- `examples/avr-nano-rainbow/src/bin/spi_rainbow.rs` — SPI-prerendered rainbow as a diagnostic / comparison binary, with NUM_LEDS=12 and a prominent header documenting the known white-ish failure mode (per ADR 007). Companion `just flash-avr-spi-rainbow` recipe
- `ferriswheel`: oversized-buffer acceptance tests for all 14 effects — confirms buffers larger than `num_leds` are accepted and excess entries are not modified
- `led-effects`: `AsyncStatusLed` trait — async counterpart of `StatusLed` for drivers with async `set_color`; `NoLed` implements it
- `rustyfarian-esp-hal-ws2812`: implements `AsyncStatusLed` for `Ws2812Rmt<'d, Async, N>` behind `async` + `led-effects` features
- `hal_c3_pulse_async`, `hal_c6_pulse_async`, `hal_esp32_pulse_async` — async blue pulse examples using `AsyncStatusLed` for ESP32-C3, C6, and WROOM-32
- `ferriswheel`: `smart-leds-compat` feature — optional `smart-leds-trait` dependency with a compile-time type-identity assertion that fails the build if the two crates resolve to incompatible `rgb` versions (no runtime impact)
- `ferriswheel`: `FireEffect::with_wrap(bool)` — circular heat diffusion for ring displays; heat wraps from tip back to base, eliminating the cold seam
- `ferriswheel`: `FireEffect::with_base_range(usize)` — configurable ignition zone width; default `num_leds.min(3)`, clamped to `1..=num_leds`
- `rustyfarian-esp-hal-ws2812`: `hal_c6_multitask_async` example — multi-task Embassy demo with cooperating render and button tasks via `embassy-sync` primitives (Chromatic Clash M1)

### Changed

- **Renamed `ws2812-pure` → `bunting`** to lift the pure-logic crate out of the crowded `ws2812-*` crates.io namespace and align it with the fairground naming family (`ferriswheel`, `pennant`). No behaviour or API changes. Migration: replace `ws2812-pure = ...` with `bunting = ...` in your `Cargo.toml`, and `use ws2812_pure::...` with `use bunting::...` in your source. Decision recorded in [`docs/features/archive/crates-io-publication-v1.md`](docs/features/archive/crates-io-publication-v1.md).
- **Renamed `led-effects` → `pennant`** to align with the fairground naming family (`ferriswheel`, `bunting`) and to claim a name that is free on crates.io — the originally chosen `lantern` was found taken on re-verification. `pennant` (a single triangular flag) pairs naturally with `bunting`, which is literally a string of pennants. No behaviour or API changes. Migration: replace `led-effects = ...` with `pennant = ...` in your `Cargo.toml`, and `use led_effects::...` with `use pennant::...` in your source. The Cargo feature flag on `rustyfarian-esp-hal-ws2812` and `rustyfarian-esp-idf-ws2812` was renamed in lockstep — `--features led-effects` callers must switch to `--features pennant`. Decision recorded in [`docs/features/archive/crates-io-publication-v1.md`](docs/features/archive/crates-io-publication-v1.md).
- `ferriswheel`: all 14 effect structs now derive `PartialEq`, enabling direct `assert_eq!` comparisons in tests
- `examples/avr-nano-rainbow/src/main.rs` — default example now drives the bit-bang backend (the recommended path per ADR 007). The previous SPI rainbow content moved to `bin/spi_rainbow.rs` as a diagnostic comparison. `just flash-avr-example` now runs the bit-bang rainbow
- `rustyfarian-avr-ws2812`: dropped the `avr-device` dependency. The bit-bang backend now uses raw inline `cli` + `SREG` save/restore asm for its critical section instead of `avr_device::interrupt::free`. This removes the deprecated `bare-metal` crate (RUSTSEC-2026-0110) and the GPL-3.0 `atdf2svd` build-tool from the workspace dep graph entirely. No behaviour change for users.
- `rustyfarian-esp-hal-ws2812`: `esp-println` moved from dev-dependency to optional dependency with per-chip feature forwarding — fixes cross-chip example builds (C3/ESP32 examples no longer conflict with C6's `esp-println` features)
- `rustyfarian-esp-hal-ws2812`: all blocking examples updated from `Ws2812Rmt::<N>` to `Ws2812Rmt::<_, N>` to match the v0.4.0 `Dm: DriverMode` type parameter
- `esp-hal` upgraded `1.0.0` → `1.1.0`; coordinated bump of the April 2026 monorepo wave: `esp-rtos 0.2 → 0.3`, `esp-bootloader-esp-idf 0.4 → 0.5`, `esp-println 0.16 → 0.17`
- `embassy-executor 0.9 → 0.10`, `embassy-sync 0.7 → 0.8`, `embassy-time 0.5.0 → 0.5.1` — aligned with `esp-rtos 0.3` transitive resolution
- All `hal_*` examples migrated to the new `esp-hal 1.1.0` RMT API: `configure_tx(&config).unwrap().with_pin(pin)` chained pattern (was `configure_tx(pin, config).unwrap()`)
- `hal_c6_multitask_async`: migrated to `embassy-executor 0.10` task-spawn pattern (`spawner.spawn(task().expect("…"))` — task functions now return `Result<SpawnToken, SpawnError>`); `EFFECT_SIGNAL` switched from `NoopRawMutex` to `CriticalSectionRawMutex` because `embassy-sync 0.8` made `NoopRawMutex` `!Sync` and it can no longer appear in a `static`
- `docs/esp-hal-1.0.0-version-matrix.md` renamed to `docs/esp-hal-version-matrix.md` and gained a current-state header for the 1.1.0 wave

### Fixed

- `ferriswheel`: `FireEffect` now picks the base-spark index with rejection sampling instead of `rng_byte() % base_range`, removing modulo bias for non-power-of-2 `with_base_range` values (negligible at the default 1–3, noticeable for wider bases)
- `ferriswheel`: corrected the `FireEffect.heat` doc comment — peak heat (255) maps to bright yellow via `fire_color`, not white
- `ferriswheel`: `MeteorEffect::new()` now clamps the default `tail_length` to `num_leds - 1`, preventing a subtract overflow when `num_leds < 7`
- Workspace `Cargo.toml`: `esp-hal` constraint comment claimed "exact 1.0.0 pinning" but the bare `"1.0.0"` constraint is `^1.0.0` to Cargo. Switched to true exact pinning with `"=1.1.0"` (and `"=…"` for every coordinated companion crate) and updated the comment to match — the workspace ignores `Cargo.lock`, so caret drift here was the actual risk
- `rustyfarian-esp-hal-ws2812`: GPIO8 RMT blocking transmit hang on ESP32-C6-DevKitC-1 (`Channel<Blocking, Tx>::transmit(&buffer).wait()` would lock up indefinitely on the onboard SK68XXMINI LED) is resolved by the `esp-hal 1.1.0` upgrade — confirmed by hardware retest (2026-04-29). The bare-metal driver can now drive the onboard LED on GPIO8 directly

## [0.4.0] - 2026-03-13

### Added

- `ferriswheel`: `RainbowCometEffect` — orbiting comet with a hue-cycling tail; each tail LED steps further along the color wheel with decreasing brightness; configurable hue, saturation, brightness, hue step, tail length, speed, direction, and decay
- `ferriswheel`: `KnightRiderEffect` — dual-headed scanner where two heads start at opposite ends, sweep toward each other, cross in the middle, and reverse independently at each end; configurable color, speed, tail length, and decay
- `hal_c6_knight_rider` and `idf_c6_knight_rider` examples for ESP32-C6
- `rustyfarian-esp-hal-ws2812`: `async` feature flag — enables async `set_pixel` and `set_pixels_slice` on `Ws2812Rmt<'d, Async, N>` using `esp-hal`'s native async RMT channel and `esp-rtos` as the Embassy executor; `Ws2812RmtBlocking` type alias provided for code that wants to avoid writing the `Blocking` type parameter explicitly
- `hal_c6_rainbow_comet_async` example — async animation loop using Embassy `Timer` to yield between frames

### Changed

- `rustyfarian-esp-idf-ws2812`: migrated from legacy RMT API (`rmt-legacy` feature) to new `esp-idf-hal 0.46` RMT API using `BytesEncoder`; `WS2812RMT::new()` no longer requires an `RmtChannel` parameter (**breaking**)
- `rustyfarian-esp-hal-ws2812`: `Ws2812Rmt` gains a `Dm: DriverMode` type parameter (`Ws2812Rmt<'d, Dm, N>`); existing blocking code can use the `Ws2812RmtBlocking<'d, N>` type alias or write `Ws2812Rmt<'d, Blocking, N>` directly

## [0.3.0] - 2026-03-10

### Added

- `ferriswheel`: five new ring effects — `BreatheEffect`, `MeteorEffect`, `TwinkleEffect`, `FireEffect`, `CylonEffect` — plus `sine_full()` utility and `RGB8` re-export; `ferriswheel` now provides twelve effects in total
- `rustyfarian-esp-hal-ws2812`: full bare-metal WS2812 RMT driver (`esp-hal 1.0.0`, `no_std`); targets ESP32-C3, ESP32-C6, and ESP32-WROOM-32
- Both drivers implement `SmartLedsWrite` from `smart-leds-trait`, enabling `brightness()` and `gamma()` iterator adapters from the `smart-leds` ecosystem
- 19 ready-to-run examples across ESP32-C3, ESP32-C6, and ESP32-WROOM-32 for both drivers; `just run <example>` and `just build-example <crate> <example>` automation

### Changed

- `ferriswheel`: `FireEffect` gradient top stop changed from white to bright yellow; flames stay in the red → orange → yellow family

### Fixed

- `ferriswheel`: `BreatheEffect` and `PulseEffect` clamp via `u8::min`/`u8::max` before range arithmetic, preventing underflow when `min_brightness > max_brightness`
- `ferriswheel`: `PulseEffect::set_color` rustdoc renamed "breathing cycle" to "pulse cycle"
- Flashing reliability: `run-example` always uses the correct v5.3.3 bootloader; bare-metal examples now include `esp_app_desc!()` to prevent boot loop; `sdkconfig.defaults` raises the main task stack to 8 KB to prevent stack overflow with 12+ LEDs in debug builds

## [0.2.0] - 2026-03-01

### Fixed

- `PulseEffect::new()` doc comment now correctly states the default `min_brightness` is `2`, not `0`
- `SpinnerEffect` tail brightness calculation now uses `u16` arithmetic with `.max(1)` instead of a separate zero-floor branch, removing a redundant `let mut`

### Added

- `NoLed` stub in `led-effects`: a zero-size `StatusLed` implementor with `type Error = Infallible` for use when no physical LED is present
- `RainbowEffect::with_hue_offset(u8)` builder for setting the initial hue offset
- `RainbowEffect::set_hue_offset(&mut self, u8)` for live hue adjustment without resetting the rotation cycle
- `PulseEffect::set_color(&mut self, RGB8)` for changing color without resetting the breathing phase
- `SpinnerEffect::set_color(&mut self, RGB8)` for changing color without resetting the spinner position
- `ChaseEffect::set_color(&mut self, RGB8)` for changing color without resetting the chase position
- `FlashEffect::set_color(&mut self, RGB8)` for changing color without resetting the duty-cycle counter
