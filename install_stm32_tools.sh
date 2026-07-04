#!/bin/bash
set -e

echo "=== Installing dfu-util and stm32flash ==="
sudo apt-get update
sudo apt-get install -y dfu-util stm32flash

echo ""
echo "=== Verifying installation ==="
dfu-util --version
stm32flash --version

echo ""
echo "=== Adding STM32 udev rule ==="
sudo tee /etc/udev/rules.d/49-stm32.rules <<EOF
SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0664", GROUP="plugdev"
EOF
sudo udevadm control --reload-rules
sudo usermod -aG plugdev $USER

echo ""
echo "=== Done! ==="
echo "To flash Klipper firmware, put STM32 in DFU mode (hold BOOT0 + press RESET), then run:"
echo "  sudo dfu-util -a 0 -s 0x08000000:leave -D ~/klipper/out/klipper.bin"
