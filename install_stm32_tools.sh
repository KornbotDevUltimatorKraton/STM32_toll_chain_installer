#!/bin/bash
set -e

# ============================================================
# STM32 Flashing Toolchain Installer for SBC Linux
# Works on: Raspberry Pi, Jetson Nano, Orange Pi 5, etc.
# NOTE: STM32CubeProgrammer (GUI) is NOT needed on SBC Linux.
#       dfu-util handles USB DFU mode flashing.
#       stm32flash handles UART/serial flashing.
# ============================================================

echo "=== [1/6] Installing system dependencies ==="
sudo apt-get update
sudo apt-get install -y \
    dfu-util \
    stm32flash \
    libusb-1.0-0 \
    libusb-1.0-0-dev \
    usbutils \
    python3 \
    python3-pip \
    git \
    make \
    gcc

echo ""
echo "=== [2/6] Verifying dfu-util and stm32flash ==="
dfu-util --version
stm32flash --version

echo ""
echo "=== [3/6] Adding STM32 DFU udev rules (USB DFU mode) ==="
sudo tee /etc/udev/rules.d/49-stm32.rules > /dev/null <<EOF
# STM32 DFU mode (dfu-util)
SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0664", GROUP="plugdev"
# STM32 ST-Link v2
SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="3748", MODE="0664", GROUP="plugdev"
# STM32 ST-Link v2.1
SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="374b", MODE="0664", GROUP="plugdev"
# STM32 Virtual COM Port
SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="5740", MODE="0664", GROUP="plugdev"
EOF
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo usermod -aG plugdev $USER
echo "udev rules applied."

echo ""
echo "=== [4/6] Installing Arduino CLI ==="
if ! command -v arduino-cli &> /dev/null; then
    curl -fsSL https://raw.githubusercontent.com/arduino/arduino-cli/master/install.sh | sh
    sudo mv ~/bin/arduino-cli /usr/local/bin/arduino-cli 2>/dev/null || true
else
    echo "arduino-cli already installed: $(arduino-cli version)"
fi

echo ""
echo "=== [5/6] Adding board support to Arduino CLI ==="
arduino-cli config init --overwrite
arduino-cli config add board_manager.additional_urls \
    https://github.com/stm32duino/BoardManagerFiles/raw/main/package_stmicroelectronics_index.json
arduino-cli core update-index

# Standard Arduino boards (Uno, Nano, Mega, Leonardo, etc.)
arduino-cli core install arduino:avr
echo "Arduino AVR core installed (Uno, Nano, Mega, Leonardo, Pro Mini...)"

# Arduino ARM boards (Arduino Due, Zero, MKR series)
arduino-cli core install arduino:sam
arduino-cli core install arduino:samd
echo "Arduino ARM/SAMD core installed (Due, Zero, MKR...)"

# STM32 boards
arduino-cli core install STMicroelectronics:stm32
echo "STM32 board core installed."

echo "All board cores installed."

echo ""
echo "=== [6/6] Done! ==="
echo ""
echo "--- DFU Mode flashing (USB, most common on SBC) ---"
echo "  1. Hold BOOT0 button on STM32, press RESET, release RESET"
echo "  2. Verify device detected:  lsusb | grep 0483"
echo "  3. Flash:  dfu-util -a 0 -s 0x08000000:leave -D firmware.bin"
echo ""
echo "--- UART/Serial flashing ---"
echo "  stm32flash -w firmware.bin -v -g 0x0 /dev/ttyUSB0"
echo ""
echo "--- Klipper firmware flash ---"
echo "  sudo dfu-util -a 0 -s 0x08000000:leave -D ~/klipper/out/klipper.bin"
echo ""
echo "NOTE: Log out and back in (or reboot) for plugdev group to take effect."
