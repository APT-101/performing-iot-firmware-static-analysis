#!/bin/bash
# Docker environment setup script for firmware analysis
# This script creates a persistent Docker container with all necessary tools

set -e

echo "[*] Creating firmware analysis Docker environment..."

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "[!] Docker is not installed. Please install Docker first."
    echo "    Visit: https://docs.docker.com/get-docker/"
    exit 1
fi

# Create workspace directories
mkdir -p ~/firmware-work
mkdir -p ~/firmware-tools
echo "[*] Created workspace directories:"
echo "    ~/firmware-work (for analysis files)"
echo "    ~/firmware-tools (for additional tools)"
echo ""

# Create persistent container
echo "[*] Creating Docker container..."
docker run -d --name firmware-analysis \
    -v ~/firmware-work:/workspace \
    -v ~/firmware-tools:/tools \
    kalilinux/kali-rolling tail -f /dev/null

if [ $? -ne 0 ]; then
    echo "[!] Failed to create container. It may already exist."
    echo "    Remove existing: docker rm -f firmware-analysis"
    exit 1
fi

echo "[*] Installing tools in container..."
docker exec firmware-analysis bash -c "
    apt update && apt upgrade -y
    apt install -y binwalk squashfs-tools ubireader jffs2reader \
        yara checksec python3 python3-pip git vim wget \
        file hexdump xz-utils lzma cpio \
        libcrypt-cipher-xs-perl liblwp-protocol-https-perl \
        bsdmainutils grep gawk sed coreutils
    pip3 install binwalk yara-python capstone pyelftools
"

echo ""
echo "[+] Docker environment ready!"
echo ""
echo "Usage commands:"
echo "  Enter container:    docker exec -it firmware-analysis bash"
echo "  Stop container:     docker stop firmware-analysis"
echo "  Start container:    docker start firmware-analysis"
echo "  Remove container:   docker rm -f firmware-analysis"
echo ""
echo "[*] Example workflow:"
echo "  1. Copy firmware:   cp firmware.bin ~/firmware-work/"
echo "  2. Enter container: docker exec -it firmware-analysis bash"
echo "  3. Analyze:         cd /workspace && binwalk -e firmware.bin"
