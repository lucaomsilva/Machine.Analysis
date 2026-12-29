# === Project Configuration ===
SHELL := /bin/bash

# Short board name -> Zephyr board target
BOARD ?= esp32s3
TARGET_esp32s3 := esp32s3_devkitc/esp32s3/procpu
TARGET_pico2w  := rpi_pico2/rp2350a/m33_0/w
TARGET := $(TARGET_$(BOARD))

BUILD_DIR := build/$(BOARD)
PORT      ?= $(firstword $(wildcard /dev/ttyUSB* /dev/ttyACM*))
BAUD      ?= 115200

# === Tool Definitions ===
# West and the SDK live inside the repository. `make setup` installs them.
WEST := .venv/bin/west
export PATH := $(CURDIR)/.venv/bin:$(PATH)
export ZEPHYR_BASE := $(CURDIR)/zephyr
export ZEPHYR_SDK_INSTALL_DIR := $(CURDIR)/.zephyr-sdk
# Zephyr also reads a variable named BOARD. Do not send our short name to it.
unexport BOARD

SIZE_esp32s3 := gnu/xtensa-espressif_esp32s3_zephyr-elf/bin/xtensa-espressif_esp32s3_zephyr-elf-size
SIZE_pico2w  := gnu/arm-zephyr-eabi/bin/arm-zephyr-eabi-size

# The Pico 2 W has no debug probe by default: copy the UF2 file to its USB drive.
FLASH_ARGS_pico2w := --runner uf2

# === Colors ===
GREEN  := \033[32m
BLUE   := \033[34m
YELLOW := \033[33m
RED    := \033[31m
NC     := \033[0m

.SILENT:

##@ General

.PHONY: help
help: ## Display this help message
	awk 'BEGIN {FS = ":.*##"; printf "Usage:\n  make $(GREEN)<target>$(NC) [BOARD=esp32s3|pico2w]\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  $(GREEN)%-14s$(NC) %s\n", $$1, $$2 } /^##@/ { printf "\n$(BLUE)%s$(NC)\n", substr($$0, 5) }' $(MAKEFILE_LIST)

.PHONY: setup
setup: ## Download Zephyr, the SDK and the Python tools into this repository
	./scripts/setup.sh

.PHONY: check-board
check-board:
	if [ -z "$(TARGET)" ]; then \
		echo -e "$(RED)Error: unknown BOARD '$(BOARD)'. Use esp32s3 or pico2w$(NC)" >&2; exit 1; \
	fi

.PHONY: check-setup
check-setup:
	if [ ! -x $(WEST) ] || [ ! -d zephyr ] || [ ! -d .zephyr-sdk/gnu ]; then \
		echo -e "$(RED)Error: the workspace is not ready. Run 'make setup'$(NC)" >&2; exit 1; \
	fi

##@ Firmware

.PHONY: build
build: check-board check-setup ## Build the firmware
	echo -e "$(BLUE)>> Building for $(TARGET)...$(NC)"
	$(WEST) build --pristine auto --board $(TARGET) --build-dir $(BUILD_DIR) app
	echo -e "$(GREEN)>> Build complete: $(BUILD_DIR)/zephyr$(NC)"

.PHONY: menuconfig
menuconfig: build ## Open the Kconfig menu (changes stay in the build directory)
	$(WEST) build --build-dir $(BUILD_DIR) --target menuconfig

.PHONY: size
size: build ## Show the size of the sections of the firmware
	.zephyr-sdk/$(SIZE_$(BOARD)) $(BUILD_DIR)/zephyr/zephyr.elf

.PHONY: clean
clean: ## Delete the build output of all boards
	rm -rf build
	echo -e "$(GREEN)>> Clean complete$(NC)"

##@ Board

.PHONY: flash
flash: build ## Write the firmware to the board (pico2w: hold BOOTSEL, connect, mount the drive)
	$(WEST) flash --build-dir $(BUILD_DIR) $(FLASH_ARGS_$(BOARD))

.PHONY: monitor
monitor: check-setup ## Open the serial console (PORT=/dev/ttyUSB0 BAUD=115200, exit: Ctrl+])
	if [ -z "$(PORT)" ]; then \
		echo -e "$(RED)Error: no serial port found. Connect the board or set PORT=$(NC)" >&2; exit 1; \
	fi
	.venv/bin/python -m serial.tools.miniterm $(PORT) $(BAUD)
