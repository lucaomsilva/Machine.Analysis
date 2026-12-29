# Machine.Analysis
Esp32, mesh network, OTA, and Display LCD


## Getting started

Linux x86_64 with `git`, `python3` (3.12 or later), `cmake`, `gcc`, `curl`, `wget`, `xz` and `make`.
All other tools are installed inside this directory, with no root access (about 4 GB).

```sh
make setup                 # once, and again when app/west.yml changes
make build BOARD=esp32s3   # or BOARD=pico2w
make flash BOARD=esp32s3
make monitor               # exit with Ctrl+]
```

Run `make` to see all targets.

| `BOARD` | Zephyr board target |
|---|---|
| `esp32s3` (default) | `esp32s3_devkitc/esp32s3/procpu` |
| `pico2w` | `rpi_pico2/rp2350a/m33_0/w` |

- **Pico 2 W, flash:** hold BOOTSEL while you connect the USB cable, then mount the drive that appears.
- **Pico 2 W, console:** the serial console is on the pins GP0 (TX) and GP1 (RX), not on USB.

| Path | Contents |
|---|---|
| `app/` | The application, and the manifest `west.yml` with the Zephyr version |
| `scripts/` | Scripts that the Makefile calls |
| `docs/` | The specification |
| `zephyr/`, `modules/`, `.zephyr-sdk/`, `.venv/` | Downloaded by `make setup`, not in Git |
