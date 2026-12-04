# Rustyfarian WS2812 Related Crates

<p align="center">
  <img src="docs/steampunk-meets-future-in-led-workshop.png"
       alt="ferriswheel — WS2812 LED effects. A steampunk lamp workshop (no_std / esp-hal) and a futuristic LED control console (std / esp-idf), with the rustyfarian ferriswheel mascot holding a rainbow LED strip in front of a glowing Ferris wheel between two ESP32 boards. One chip. Two universes."
       width="720">
</p>

[![CI](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/rust.yml/badge.svg)](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/rust.yml)
[![License](https://img.shields.io/badge/license-MIT%2FApache--2.0-blue.svg)](#license)
[![Rust](https://img.shields.io/badge/rust-1.88%2B%20pure%20and%20avr%20%7C%201.95%2B%20esp%20drivers-orange.svg)](https://www.rust-lang.org)
[![cargo fmt](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/fmt.yml/badge.svg)](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/fmt.yml)
[![cargo clippy](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/clippy.yml/badge.svg)](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/clippy.yml)
[![cargo audit](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/audit.yml/badge.svg)](https://github.com/datenkollektiv/rustyfarian-ws2812/actions/workflows/audit.yml)

Library-only workspace providing WS2812 (NeoPixel) LED support for ESP32 and `no_std` embedded Rust projects.
No application code — just reusable, composable crates.
MSRV is Rust 1.88 for the pure crates and the AVR driver, and 1.95 for the two ESP driver crates (`esp-hal 1.2` requires it); the floor cannot rise while AVR builds on a pinned nightly that reports 1.88.

> **Note:** Large parts of this library (and its documentation) were developed with the assistance of AI tools.
> All generated code has been reviewed and curated by the maintainer.

TL;DR Grab an ESP32-C6 board and check it out:

```sh
just run idf_c6_effects
```

## Vision

> Provide reusable, sans-io WS2812 LED crates for embedded Rust developers —
> pure logic first, hardware wrappers thin, everything testable without hardware.

**We are building this for:** Embedded Rust developers building WS2812-based LED projects on ESP32 or AVR — the two first-class supported MCU families — who want testable, composable building blocks rather than monolithic driver crates.

**Long-term goals:**
- Animation vocabulary on demand — ring effects users find without forking
- Complete `no_std` / embassy support via `rustyfarian-esp-hal-ws2812`
- Ecosystem currency across ESP32 and AVR — timely adoption of new chip variants, HAL releases, and toolchain shifts

**Out of scope:** Application code, demo or networking projects (e.g. ESP-NOW demos live in separate workspaces), exhaustive pre-built animation catalogues, matrix-first effect vocabulary, and anything that doesn't serve the embedded WS2812 use case.

*Full vision, success signals, and open questions: [VISION.md](./VISION.md)*

## Rustyfarian Philosophy

This library embodies the principle of **extracting testable pure logic from hardware-specific code**—a pattern common in application development but rare in embedded Rust.

- Pure functions belong in `no_std` crates (`bunting`, `pennant`, `ferriswheel`)
- Hardware-specific wrappers should be thin, delegating logic to pure functions
- If you can unit test it without hardware, it should be in a testable crate
- Ring-specific animations live in `ferriswheel` so they can be reused and tested independently

The radical separation into multiple crates means `bunting` (color conversion logic) and `ferriswheel` (ring animations) can be fully unit-tested on your laptop without an ESP32 or ESP toolchain.
Most embedded LED libraries require a device to verify even pure logic.

Where [`blinksy`](https://crates.io/crates/blinksy) targets spatial LED *installations* (panels, art, 1D/2D/3D layouts) with a coordinate-driven pattern model, `ferriswheel` targets embedded *rings* with a small, testable effect loop — the two are complementary, not competing.

See [Why Yet Another WS2812 Crate?](docs/why-yet-another-ws2812-crate.md) for the full design rationale, and [docs/blinksy-ecosystem-evaluation.md](docs/blinksy-ecosystem-evaluation.md) for the side-by-side comparison.

## Rustyfarian Family

`rustyfarian-ws2812` is one repo in the **rustyfarian** family — composable embedded-Rust libraries for battery-powered ESP32 field deployments (e.g. remote beehive monitoring over LoRaWAN).

```mermaid
graph TD
    app["rustyfarian-rgb-clock<br/>reference application"]
    net["rustyfarian-network<br/>Wi-Fi · MQTT · LoRa · ESP-NOW · OTA"]
    leds["rustyfarian-ws2812<br/>WS2812 / NeoPixel effects<br/>(this repo)"]
    pwr["rustyfarian-power<br/>battery · deep sleep · rail gating"]
    periph["rustyfarian-peripherals<br/>pins · debounce · encoders · buttons · tones"]
    app --> leds
    app --> net
    app -.-> pwr
    app -.-> periph
    net --> leds
    net -.->|PowerRailGate| pwr
```

Solid edge: depends on it today.
Dotted edge: a natural fit, not adopted yet.

| Repo                                                                             | Role                                                    |
|:---------------------------------------------------------------------------------|:--------------------------------------------------------|
| **rustyfarian-ws2812** (this repo)                                               | WS2812 / NeoPixel LED effects and drivers               |
| [rustyfarian-network](https://github.com/datenkollektiv/rustyfarian-network)     | Wi-Fi, MQTT, LoRa, ESP-NOW, OTA                         |
| [rustyfarian-peripherals](https://github.com/datenkollektiv/rustyfarian-peripherals) | Pins, debounce, encoders, buttons, tones            |
| [rustyfarian-power](https://github.com/datenkollektiv/rustyfarian-power)         | Battery monitoring, deep sleep, power rail gating       |
| [rustyfarian-rgb-clock](https://github.com/datenkollektiv/rustyfarian-rgb-clock) | Reference application tying the libraries together      |

## Crates

| Crate                                                             | Description                                                                                                                                             | Target              | crates.io                                                                                                                                   | docs.rs                                                                                                            |
|:------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------|:--------------------|:--------------------------------------------------------------------------------------------------------------------------------------------|:-------------------------------------------------------------------------------------------------------------------|
| [`ferriswheel`](crates/ferriswheel)                               | RGB LED ring animations (rainbow, pulse, breathe, spinner, meteor, twinkle, fire, cylon, knight rider, chase, flash, progress, sections, rainbow comet) | `no_std` compatible | [![crates.io version](https://img.shields.io/crates/v/ferriswheel.svg)](https://crates.io/crates/ferriswheel)                               | [![docs.rs](https://img.shields.io/docsrs/ferriswheel)](https://docs.rs/ferriswheel)                               |
| [`pennant`](crates/pennant)                                       | LED status effects (pulse, simple LED adapter)                                                                                                          | `no_std` compatible | [![crates.io version](https://img.shields.io/crates/v/pennant.svg)](https://crates.io/crates/pennant)                                       | [![docs.rs](https://img.shields.io/docsrs/pennant)](https://docs.rs/pennant)                                       |
| [`bunting`](crates/bunting)                                       | Pure Rust WS2812 utilities (color conversion, bit encoding); also provides `grid` — pure data-layout types for matrix displays                          | `no_std` compatible | [![crates.io version](https://img.shields.io/crates/v/bunting.svg)](https://crates.io/crates/bunting)                                       | [![docs.rs](https://img.shields.io/docsrs/bunting)](https://docs.rs/bunting)                                       |
| [`rustyfarian-esp-idf-ws2812`](crates/rustyfarian-esp-idf-ws2812) | WS2812 driver using ESP-IDF RMT peripheral                                                                                                              | ESP-IDF (std)       | [![crates.io version](https://img.shields.io/crates/v/rustyfarian-esp-idf-ws2812.svg)](https://crates.io/crates/rustyfarian-esp-idf-ws2812) | [![readme](https://img.shields.io/badge/docs-readme-blue)](crates/rustyfarian-esp-idf-ws2812/README.md)            |
| [`rustyfarian-esp-hal-ws2812`](crates/rustyfarian-esp-hal-ws2812) | WS2812 driver using esp-hal RMT peripheral                                                                                                              | esp-hal (no_std)    | [![crates.io version](https://img.shields.io/crates/v/rustyfarian-esp-hal-ws2812.svg)](https://crates.io/crates/rustyfarian-esp-hal-ws2812) | [![docs.rs](https://img.shields.io/docsrs/rustyfarian-esp-hal-ws2812)](https://docs.rs/rustyfarian-esp-hal-ws2812) |
| [`rustyfarian-avr-ws2812`](crates/rustyfarian-avr-ws2812)         | WS2812 driver for AVR — cycle-counted bit-bang and SPI prerendered backends (`embedded-hal` 1.0)                                                        | AVR (no_std)        | [![crates.io version](https://img.shields.io/crates/v/rustyfarian-avr-ws2812.svg)](https://crates.io/crates/rustyfarian-avr-ws2812)         | [![docs.rs](https://img.shields.io/docsrs/rustyfarian-avr-ws2812)](https://docs.rs/rustyfarian-avr-ws2812)         |

> **Note:** For `rustyfarian-avr-ws2812`, the cycle-counted bit-bang backend (feature `bitbang`) is recommended; the SPI backend is an additional option (see [ADR 007](docs/adr/007-avr-ws2812-driver-strategy.md)).

## Examples

The project includes ready-to-run examples for ESP32-C3, ESP32-C6, ESP32-WROOM-32, and ESP32-S3 using both drivers.
Each example name encodes the driver, chip, and effect: `{driver}_{chip}_{effect}`.

| Example                      | Driver           | Board / Chip               | Effect                 | Data GPIO  | Notes                                                                               |
|:-----------------------------|:-----------------|:---------------------------|:-----------------------|:-----------|:------------------------------------------------------------------------------------|
| `hal_c3_pulse`               | esp-hal (no_std) | ESP32-C3                   | Pulse                  | GPIO4      |                                                                                     |
| `hal_c3_colors`              | esp-hal (no_std) | ESP32-C3                   | Solid colours (bench)  | GPIO4      | Red, green, blue, white, off, 3 s each; prints each change                          |
| `hal_c6_pulse`               | esp-hal (no_std) | ESP32-C6                   | Pulse                  | GPIO18     |                                                                                     |
| `hal_esp32_pulse`            | esp-hal (no_std) | ESP32-WROOM-32             | Pulse                  | GPIO4      |                                                                                     |
| `hal_s3_pulse`               | esp-hal (no_std) | ESP32-S3 (CrowPanel 1.28") | Pulse                  | GPIO48     |                                                                                     |
| `hal_c6_breathe_color`       | esp-hal (no_std) | ESP32-C6                   | Breathe (hue cycling)  | GPIO18     |                                                                                     |
| `hal_c6_meteor`              | esp-hal (no_std) | ESP32-C6                   | Meteor / comet         | GPIO18     |                                                                                     |
| `hal_c6_twinkle`             | esp-hal (no_std) | ESP32-C6                   | Twinkle / starfield    | GPIO18     |                                                                                     |
| `hal_c6_fire`                | esp-hal (no_std) | ESP32-C6                   | Fire                   | GPIO18     |                                                                                     |
| `hal_c6_cylon`               | esp-hal (no_std) | ESP32-C6                   | Cylon / scanner        | GPIO18     |                                                                                     |
| `hal_c6_knight_rider`        | esp-hal (no_std) | ESP32-C6                   | Knight Rider / scanner | GPIO18     |                                                                                     |
| `hal_c6_rainbow_comet`       | esp-hal (no_std) | ESP32-C6                   | Rainbow comet          | GPIO18     |                                                                                     |
| `hal_c6_rainbow_comet_async` | esp-hal (no_std) | ESP32-C6                   | Rainbow comet (async)  | GPIO18     | `--features embassy`                                                                |
| `hal_c3_pulse_async`         | esp-hal (no_std) | ESP32-C3                   | Pulse (async)          | GPIO4      | `--features embassy`; all 12 LEDs, async twin of `hal_c3_pulse`                     |
| `hal_c6_pulse_async`         | esp-hal (no_std) | ESP32-C6                   | Pulse (async)          | GPIO18     | `--features embassy`; all 12 LEDs, async twin of `hal_c6_pulse`                     |
| `hal_esp32_pulse_async`      | esp-hal (no_std) | ESP32-WROOM-32             | Pulse (async)          | GPIO4      | `--features embassy`; all 12 LEDs, async twin of `hal_esp32_pulse`                  |
| `hal_s3_pulse_async`         | esp-hal (no_std) | ESP32-S3 (CrowPanel 1.28") | Pulse (async)          | GPIO48     | `--features embassy`; all 5 LEDs, async twin of `hal_s3_pulse`                      |
| `hal_c6_smart_leds`          | esp-hal (no_std) | ESP32-C6                   | smart-leds interop     | GPIO18     | `--features smart-leds`                                                             |
| `idf_c3_rainbow`             | ESP-IDF (std)    | ESP32-C3                   | Rainbow                | GPIO4      |                                                                                     |
| `idf_c3_pulse`               | ESP-IDF (std)    | ESP32-C3                   | Pulse                  | GPIO4      | Counterpart of `hal_c3_pulse`                                                       |
| `idf_c3_colors`              | ESP-IDF (std)    | ESP32-C3                   | Solid colours (bench)  | GPIO4      | Counterpart of `hal_c3_colors`; same serial lines                                   |
| `idf_c6_rainbow`             | ESP-IDF (std)    | ESP32-C6                   | Rainbow                | GPIO18     |                                                                                     |
| `idf_esp32_rainbow`          | ESP-IDF (std)    | ESP32-WROOM-32             | Rainbow                | GPIO4      |                                                                                     |
| `idf_s3_rainbow`             | ESP-IDF (std)    | ESP32-S3 (CrowPanel 1.28") | Rainbow                | GPIO48     | Provides the S3 bootloader for HAL flashing                                         |
| `idf_c6_breathe_color`       | ESP-IDF (std)    | ESP32-C6                   | Breathe (hue cycling)  | GPIO18     |                                                                                     |
| `idf_c6_effects`             | ESP-IDF (std)    | ESP32-C6                   | Multi-effect sequence  | GPIO18     |                                                                                     |
| `idf_c6_meteor`              | ESP-IDF (std)    | ESP32-C6                   | Meteor / comet         | GPIO18     |                                                                                     |
| `idf_c6_twinkle`             | ESP-IDF (std)    | ESP32-C6                   | Twinkle / starfield    | GPIO18     |                                                                                     |
| `idf_c6_fire`                | ESP-IDF (std)    | ESP32-C6                   | Fire                   | GPIO18     |                                                                                     |
| `idf_c6_cylon`               | ESP-IDF (std)    | ESP32-C6                   | Cylon / scanner        | GPIO18     |                                                                                     |
| `idf_c6_knight_rider`        | ESP-IDF (std)    | ESP32-C6                   | Knight Rider / scanner | GPIO18     |                                                                                     |
| `idf_c6_rainbow_comet`       | ESP-IDF (std)    | ESP32-C6                   | Rainbow comet          | GPIO18     |                                                                                     |
| `idf_c6_smart_leds`          | ESP-IDF (std)    | ESP32-C6                   | smart-leds interop     | GPIO18     | `--features smart-leds`                                                             |
| `avr-nano-rainbow`           | AVR SPI (no_std) | Arduino Nano (ATmega328P)  | Rainbow                | D11 (MOSI) | Standalone project — see [docs/avr-getting-started.md](docs/avr-getting-started.md) |

Flash and open the serial monitor on a connected board:

```sh
just run hal_c6_pulse
```

Build only (no board required):

```sh
just build-example hal_c6_pulse
just build-example idf_c3_rainbow
```

HAL examples (`hal_*`) require the bare-metal target:

```sh
rustup target add riscv32imac-unknown-none-elf
```

IDF examples (`idf_*`) require `cargo +esp` (install via `espup`).
The ESP32-WROOM-32 and ESP32-S3 examples additionally use the Xtensa toolchain (`+esp`), with targets `xtensa-esp32-espidf` / `xtensa-esp32s3-espidf` for ESP-IDF and `xtensa-esp32-none-elf` / `xtensa-esp32s3-none-elf` for esp-hal.

## Usage

All crates are published on crates.io.

For `no_std` projects that only need the pure utilities:

```toml
[dependencies]
ferriswheel = "0.10"
pennant = "0.10"
bunting = "0.10"
```

`pennant` ships the `StatusLed`/`AsyncStatusLed` traits, `PulseEffect`, and `NoLed` by default.
Enable the `hal` feature for the `SimpleLed` adapter (RGB → on/off GPIO via `embedded-hal` 1.0, with a `Polarity` option for active-low LEDs):

```toml
pennant = { version = "0.10", features = ["hal"] }
```

For ESP32 projects, pick the driver that matches your stack.

Bare-metal / `no_std` (`esp-hal`, defaults to ESP32-C6):

```toml
rustyfarian-esp-hal-ws2812 = { version = "0.10" }
```

ESP-IDF / `std`:

```toml
rustyfarian-esp-idf-ws2812 = { version = "0.10" }
```

AVR (requires nightly and the `bitbang` feature):

```toml
rustyfarian-avr-ws2812 = { version = "0.10", features = ["bitbang"] }
```

To track the unreleased `main` branch (e.g. for contributors):

```toml
[dependencies]
ferriswheel = { git = "https://github.com/datenkollektiv/rustyfarian-ws2812" }
pennant = { git = "https://github.com/datenkollektiv/rustyfarian-ws2812", default-features = false }
bunting = { git = "https://github.com/datenkollektiv/rustyfarian-ws2812" }
```

## Example

```rust
use rustyfarian_esp_idf_ws2812::Ws2812Rmt;
use pennant::PulseEffect;
use rgb::RGB8;

// Initialize driver
let mut driver = Ws2812Rmt::new(gpio_pin)?;

// Set a single pixel
driver.set_pixel(RGB8::new(255, 0, 0))?;

// Use pulse animation
let mut pulse = PulseEffect::new();
loop {
    let color = pulse.update(RGB8::new(0, 0, 255));
    driver.set_pixel(color)?;
    // delay...
}
```

### Rainbow Effect

For LED rings, use `RainbowEffect` from the `ferriswheel` crate:
`RainbowEffect::new(num_leds)` accepts `1..=MAX_LEDS` LEDs (currently 256).

```rust
use rustyfarian_esp_idf_ws2812::Ws2812Rmt;
use ferriswheel::{RainbowEffect, Direction, RGB8};

let mut driver = Ws2812Rmt::new(gpio_pin)?;

let mut rainbow = RainbowEffect::new(12)?
    .with_speed(2)?
    .with_brightness(128)
    .with_direction(Direction::Clockwise);

let mut buffer = [RGB8::default(); 12];

loop {
    rainbow.update(&mut buffer)?;
    driver.set_pixels_slice(&buffer)?;
    // delay...
}
```

## Development

A [`justfile`](justfile) provides all common development tasks.
The workspace defaults to the ESP32 target, so `just` recipes override the target automatically for platform-independent crates.

List available recipes:

```sh
just
```

Common workflows:

```sh
just verify
```

```sh
just pre-commit
```

```sh
just ci
```

### IDF Troubleshooting

If `sdkconfig.defaults` changes have no effect after a rebuild, `esp-idf-sys` may not have re-run its build script.
Clear the stale cache with:

```sh
just clean-idf
```

Then rebuild the IDF example to repopulate build artifacts before flashing.

## License

Licensed under either of

- [Apache License, Version 2.0](LICENSE-APACHE)
- [MIT License](LICENSE-MIT)

at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in the work by you, as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
