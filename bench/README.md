# Bench

Guided, rerunnable hardware checks, driven by [`rustyfarian-bench`](https://github.com/datenkollektiv/rustyfarian-bench).

| Board                                | Directory              | Last full pass |
|:-------------------------------------|:-----------------------|:---------------|
| CrowPanel 1.28" HMI (S3)             | [s3/](s3/)             | open           |
| ESP32-C3-DevKitM-1 (ESP32-C3-MINI-1) | [c3-mini1/](c3-mini1/) | 2026-11-14     |
| ESP32-C6-DevKitC-1                   | [c6/](c6/)             | open           |
| ESP32-WROOM-32 DevKit                | [esp32/](esp32/)       | open           |
| Arduino Nano                         | [avr/](avr/)           | open           |

A full pass is every check of the board in both `--unattended` and `--attended` mode.

espflash cannot identify the Nano, so the bench finds it by its USB identity (`usb_id` in `bench.toml`) instead.

## Running a check

From this repo's root; `just bench` runs `rustyfarian-bench` v0.5.0 from GitHub, or from a local checkout if `RUSTYFARIAN_BENCH` points at one:

```sh
just bench s3
just bench c3-mini1
```

One board per command; it runs every check for that board in turn.
More targets:

```sh
just bench s3 pulse
just bench hal_s3_pulse_async --no-build
just bench c3-mini1 --port /dev/cu.usbmodemXXXX
just bench-list
just bench-detect
```

`s3 pulse` runs one check (hal, then offers the async twin); pin `--port` while another board is attached.
From the bench checkout instead: `just bench rustyfarian-ws2812 s3`.

The runner builds, waits for the board, flashes, resets into the app, captures serial output and guides each step.

> Note: The first run on a board takes longer: the hal examples are flashed with the IDF-built bootloader, because the one bundled with espflash 4.x refuses them.
> `just flash` automatically builds `idf_<board>_rainbow` once to produce it.

## Remote bench

`just bench-submit BOARD EXAMPLE` builds here, writes the merged image (`just bench-image`), uploads it with the scenario to a bench host's `rustyfarian-bench serve`, waits, and exits with the verdict.

```sh
just bench-submit c6 hal_c6_pulse
just bench-boards
```

The settings come from the environment first, otherwise from `shared-secrets/secrets.env`, a SOPS-encrypted dotenv decrypted in memory only (`scripts/bench-remote-env.sh`, as in the sibling rustyfarian repos):

| Key                        | Required | Meaning                                            |
|:---------------------------|:---------|:---------------------------------------------------|
| `RUSTYFARIAN_BENCH_URL`    | yes      | Bench host, e.g. `https://bench.example.net:8443`  |
| `RUSTYFARIAN_BENCH_TOKEN`  | yes      | Bearer token                                       |
| `RUSTYFARIAN_BENCH_CA_B64` | no       | Base64 of the bench's private CA certificate (PEM) |

- An exported `RUSTYFARIAN_BENCH_CA` (a PEM file path) wins over `RUSTYFARIAN_BENCH_CA_B64`.
- `shared-secrets/` and `.sops.yaml` are git-ignored, because this repository is public; set them up once, then run `just secrets-edit`.
- `--check NAME`, `--no-build` and `--image PATH` pass through.
- The remote run is unattended: only the steps without a `confirm` or `attended = true` run, so its verdict is never a full pass.
- The host picks a board by chip, and its boards may carry no LED ring: a remote pass shows the firmware boots and soaks without a crash, not what the LEDs show.

## Layout

- `bench.toml` — build/flash commands and the boards.
- `<board>/<check>.toml` — one scenario: the examples it runs and the shared steps.
- `<board>/logs/` — captured serial output per run (gitignored).
- `<board>/results.jsonl` — one JSON line per example run (gitignored).

## What is different from an input bench

Every board starts with the same two checks, `pulse` and `rainbow` (order set by `checks` in `bench.toml`).
On the ESP boards `pulse` covers esp-hal (blocking and async) and `rainbow` covers ESP-IDF, since the plain rainbow exists only as an ESP-IDF example; each board README names the tier per check.
Those examples print nothing, so verdicts are `confirm` steps for the operator plus `duration` steps that fail on a crash.
Every check splits into an unattended part (logs, soaks, crash watches) and an attended part (a 60 s watch, then one question).
`just bench <board> --unattended` runs the first and needs nobody; `just bench <board> --attended` runs the second; a full pass needs both.
Nothing waits for Enter: the attended watch starts by itself with a 60 s countdown, and Enter ends it early once you have seen enough (recorded as `ended by operator after N s of 60 s`).
The other C3 fixtures log over serial, so their checks are `expect` steps like an input bench.
The frame sweep self-reports `PASS`/`FAIL` per cycle; the comet reports an error count every second.
Visual checks get their own slow fixture (`hal_c3_colors`: one solid colour at a time, 3 s each); effect patterns are too fast to judge by eye.
Pin `--port` when another board is attached: detection probes every candidate port with espflash, which resets whatever is on it.
