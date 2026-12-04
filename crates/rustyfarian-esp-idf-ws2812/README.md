# rustyfarian-esp-idf-ws2812

[![crates.io version](https://img.shields.io/crates/v/rustyfarian-esp-idf-ws2812.svg)](https://crates.io/crates/rustyfarian-esp-idf-ws2812)
[![docs.rs docs](https://img.shields.io/docsrs/rustyfarian-esp-idf-ws2812)](https://docs.rs/rustyfarian-esp-idf-ws2812)

WS2812 (NeoPixel) LED driver using the ESP-IDF RMT peripheral.

Drives WS2812/NeoPixel addressable LEDs on any ESP32 variant that supports
RMT via ESP-IDF. Provides `set_pixel` and `set_pixels_slice` for direct use,
and implements `SmartLedsWrite` for the `smart-leds` ecosystem.
Returns a typed `Error` that implements `core::error::Error`. Blocking-only; for bare-metal
`async` support see `rustyfarian-esp-hal-ws2812`.

Part of the [`rustyfarian-ws2812`](https://github.com/datenkollektiv/rustyfarian-ws2812)
workspace alongside [`rustyfarian-esp-hal-ws2812`](https://crates.io/crates/rustyfarian-esp-hal-ws2812)
(bare-metal, `no_std`), [`rustyfarian-avr-ws2812`](https://crates.io/crates/rustyfarian-avr-ws2812)
(AVR), and the pure-logic crates [`ferriswheel`](https://crates.io/crates/ferriswheel),
[`pennant`](https://crates.io/crates/pennant), and [`bunting`](https://crates.io/crates/bunting).

## Example

```rust
use rustyfarian_esp_idf_ws2812::Ws2812Rmt;
use rgb::RGB8;

let mut led = Ws2812Rmt::new(peripherals.pins.gpio8)?;

led.set_pixel(RGB8::new(255, 0, 0))?;

let colors = [RGB8::new(255, 0, 0), RGB8::new(0, 255, 0), RGB8::new(0, 0, 255)];
led.set_pixels_slice(&colors)?;
```

## Firmware Requirements

The driver is built against `esp-idf-hal` 0.48 (`esp-idf-sys` 0.39).
`esp-idf-sys` is a `links` crate, so the firmware and every other crate in it must use the same `esp-idf-hal` 0.48 line.

When ESP-IDF is built with picolibc (the default since ESP-IDF v6.0, an option since v5.5), the firmware must pass `--cfg espidf_picolibc` in the rustflags of its ESP-IDF target; `esp-idf-sys` 0.39 fails the build otherwise.
Set it in the firmware's own `.cargo/config.toml`, because Cargo does not read this crate's configuration:

```toml
[target.riscv32imac-esp-espidf]
rustflags = ["--cfg", "espidf_time64", "--cfg", "espidf_picolibc"]
```

Leave the flag out when ESP-IDF is built with newlib (the default up to v5.x); `esp-idf-sys` rejects that mismatch too.

## Long Frames and Radios

The RMT channel is refilled from the RMT interrupt service routine (ISR), so task latency does not delay the refill.
That tolerates a busy task, but it is not hard real time: other interrupts can still delay it.

The RMT TX ISR is not IRAM-safe by default (`CONFIG_RMT_TX_ISR_CACHE_SAFE`, `CONFIG_RMT_ISR_IRAM_SAFE` before ESP-IDF 5.5, defaults to `n`), and it runs at a low or medium shared interrupt priority.
Do not enable `CONFIG_RMT_ISR_IRAM_SAFE` or, from ESP-IDF 5.5, `CONFIG_RMT_TX_ISR_CACHE_SAFE`.
With the setting on, `Ws2812Rmt::new` can fail with `ESP_ERR_INVALID_ARG` ("on_trans_done callback not in IRAM"), because esp-idf-hal registers its flash-resident ISR handler as the `on_trans_done` callback.
Other invalid configurations can also return `ESP_ERR_INVALID_ARG`, so the constructor's error names the setting as a likely cause rather than the only one.
On a downstream ESP32-C3 bench, the firmware with the setting on failed to start and rolled back its OTA image.
With the default, the ring stayed clean through a 1.6 MB OTA download (about 17 s, about 170 frames; one run, no analyser).

Every frame waits at least `WS2812_RESET_US` (280 µs) after the end of the previous one so the LEDs latch.
The driver busy-waits only for the remainder of that interval.

## Supported Boards

Any ESP32 variant with RMT support via ESP-IDF.
`Ws2812Rmt::new()` uses one RMT memory block per driver, sized by `SOC_RMT_MEM_WORDS_PER_CHANNEL`:
48 symbols on ESP32-C3, C6, S3 and H2, and 64 on ESP32 and S2.
ESP-IDF rejects a smaller value, and the C3 and C6 have only two TX channels, so one block matters.
Use [`new_with_channel_config`](https://docs.rs/rustyfarian-esp-idf-ws2812) for other tuning.

| Board                    | GPIO                 |
|:-------------------------|:---------------------|
| ESP32-C3-DevKit-Rust-1   | GPIO2                |
| ESP32-C3-DevKitC-02      | GPIO8                |
| ESP32-C6-DevKitC-1       | GPIO8                |
| Classic ESP32 / WROOM-32 | any RMT-capable GPIO |

## Features

| Feature      | Default  | Description                                                |
|:-------------|:---------|:-----------------------------------------------------------|
| `pennant`    | yes      | implements [`pennant::StatusLed`](https://docs.rs/pennant) |
| `smart-leds` | no       | enables `smart-leds` brightness and gamma adapters         |

## Documentation

Full API docs at [docs.rs/rustyfarian-esp-idf-ws2812](https://docs.rs/rustyfarian-esp-idf-ws2812).

## License

Dual-licensed under MIT or Apache-2.0.

## Changelog

See the [workspace CHANGELOG](https://github.com/datenkollektiv/rustyfarian-ws2812/blob/main/CHANGELOG.md)
for release notes across all crates.
