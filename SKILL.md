---
name: performing-iot-firmware-static-analysis
description: >
  Performs comprehensive static analysis of IoT firmware images without requiring physical hardware or runtime execution.
  This skill specializes in offline firmware security assessment including extraction, filesystem analysis, binary reverse engineering,
  credential harvesting, vulnerability scanning, and malware detection. Use this skill whenever analyzing IoT firmware, router firmware,
  embedded device software, Android-based IoT devices, or when users mention firmware security, reverse engineering, or static analysis of embedded systems.
  This is the definitive skill for firmware-only analysis - no hardware required, no emulation needed.
  The skill now includes advanced deep analysis techniques for Android-based IoT devices, kernel security analysis,
  credential harvesting, and startup script analysis.
  **中文报告输出**: 强制要求所有分析结果使用中文输出完整的测试结果和过程文档，包括详细的分析步骤、发现的安全问题、修复建议和风险评级。
domain: cybersecurity
subdomain: firmware-analysis
tags: [IoT, firmware, static-analysis, reverse-engineering, embedded-security, binary-analysis]
version: 2.1.0
author: mahipal
license: Apache-2.0
---

# Performing IoT Firmware Static Analysis

## When to Use

- Analyzing IoT firmware images from vendors or downloaded from update servers
- Conducting security assessments of embedded devices without physical access
- Reverse engineering proprietary firmware formats or custom filesystems
- Hunting for backdoors, hardcoded credentials, or malware in firmware
- Evaluating firmware security before deployment in enterprise/industrial environments
- Extracting IoCs and analyzing firmware-based malware campaigns
- Checking for known vulnerabilities in embedded Linux components
- Auditing OTA update mechanisms and firmware integrity controls

**Do not use** for runtime exploitation, hardware debugging (UART/JTAG), or when physical device access is required - use `performing-iot-security-assessment` instead.

## Prerequisites

- **Firmware analysis tools**: binwalk (`pip install binwalk`), firmwalker, Firmware Analysis Toolkit (FAT)
- **CVE vulnerability scanning**: cve-bin-tool for automated CVE detection in binary components
- **Reverse engineering**: Ghidra (with ARM/MIPS support), IDA Pro (optional), radare2
- **Binary analysis**: checksec, strings, objdump, readelf
- **Filesystem tools**: unsquashfs, debugfs for ext filesystems
- **Scripting**: Python 3.x for custom analysis scripts
- **YARA**: For malware signature matching

**No physical hardware required** - all analysis is performed on firmware images.

## Environment Setup and Tool Installation

### Option 1: Docker with Kali Linux (Recommended)

Using a Kali Linux Docker container provides all necessary tools pre-installed and ensures an isolated analysis environment.

```bash
# Pull and run Kali Linux container
docker pull kalilinux/kali-rolling
docker run -it --name firmware-analysis \
    -v $(pwd)/firmware:/firmware \
    -v $(pwd)/analysis:/analysis \
    kalilinux/kali-rolling

# Inside container, install basic tools
apt update
apt install -y binwalk squashfs-tools \
    ubireader jffs2reader \
    yara checksec \
    python3 python3-pip \
    git vim wget curl

# Install additional Python tools
pip3 install binwalk yara-python
```

**Persistent analysis environment**:
```bash
# Create persistent container with all tools
docker run -it --name firmware-analysis-persistent \
    -v ~/firmware-analysis:/workspace \
    kalilinux/kali-rolling bash

# Inside container, install full toolset
apt update && apt upgrade -y
apt install -y \
    # Firmware extraction
    binwalk squashfs-tools ubireader jffs2reader \
    cramfsck yaffs2utils cpio \
    # Binary analysis
    checksec radare2 ghidra \
    # Python tools
    python3 python3-pip python3-dev \
    # Utility tools
    yara git wget curl vim \
    # Network analysis (optional)
    wireshark tcpdump nmap

# Install Python-based tools
pip3 install binwalk yara-python capstone unicorn \
    pyelftools ansible cryptography

# Save container as image
docker commit firmware-analysis-persistent kali-firmware-tools:latest
```

### Option 2: Native Installation

Install tools directly on your Linux system:

```bash
# Debian/Ubuntu
sudo apt update
sudo apt install -y \
    binwalk squashfs-tools \
    ubireader jffs2reader \
    yara checksec \
    python3 python3-pip \
    git vim

# Install binwalk via pip (latest version)
pip3 install binwalk --upgrade

# Install checksec (if not in package manager)
git clone https://github.com/slimm609/checksec.sh.git
cd checksec.sh
sudo cp checksec /usr/local/bin/
```

**Arch Linux**:
```bash
sudo pacman -S binwalk squashfs-tools yara python-pip
pip install binwalk --upgrade
```

**Fedora/RHEL**:
```bash
sudo dnf install -y binwalk squashfs-tools yara python3-pip
pip3 install binwalk --upgrade
```

### Option 3: Automated Setup Script

Create an automated setup script for rapid environment deployment:

```bash
#!/bin/bash
# firmware_analysis_setup.sh

set -e

echo "[*] Installing firmware analysis tools..."

# Detect OS
if [ -f /etc/debian_version ]; then
    PKG_MANAGER="apt"
    sudo apt update
elif [ -f /etc/arch-release ]; then
    PKG_MANAGER="pacman"
elif [ -f /etc/redhat-release ]; then
    PKG_MANAGER="dnf"
else
    echo "Unsupported OS"
    exit 1
fi

# Install core tools
case $PKG_MANAGER in
    apt)
        sudo apt install -y binwalk squashfs-tools \
            ubireader jffs2reader yara \
            python3 python3-pip git vim
        ;;
    pacman)
        sudo pacman -S --needed binwalk squashfs-tools \
            yara python-pip git vim
        ;;
    dnf)
        sudo dnf install -y binwalk squashfs-tools \
            yara python3-pip git vim
        ;;
esac

# Install Python tools
pip3 install binwalk --upgrade
pip3 install yara-python capstone pyelftools

# Download and install checksec
if ! command -v checksec &> /dev/null; then
    git clone https://github.com/slimm609/checksec.sh.git /tmp/checksec
    sudo cp /tmp/checksec/checksec /usr/local/bin/
    rm -rf /tmp/checksec
fi

echo "[+] Installation complete!"
echo "[*] Verify with: binwalk --help"
```

### Tool-Specific Installation

**Binwalk** (firmware extraction):
```bash
# Method 1: pip (recommended for latest features)
pip3 install binwalk --upgrade

# Method 2: system package
apt install binwalk  # Debian/Ubuntu
pacman -S binwalk    # Arch

# Method 3: from source
git clone https://github.com/ReFirmLabs/binwalk.git
cd binwalk
sudo python3 setup.py install
```

**UBIReader** (UBI/UBIFS filesystems):
```bash
# Install from source
git clone https://github.com/jrspruitt/ubi_reader.git
cd ubi_reader
sudo python3 setup.py install

# Or via pip
pip3 install ubi-reader
```

**YARA** (malware signature matching):
```bash
# System package
apt install yara  # Debian/Ubuntu

# Python bindings
pip3 install yara-python
```

**Ghidra** (reverse engineering):
```bash
# Download from GitHub
wget https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_11.0_build/ghidra_11.0_PUBLIC_20231222.zip

# Extract and run
unzip ghidra_*.zip
cd ghidra_*/
./ghidraRun
```

**checksec** (binary security checks):
```bash
# From source
git clone https://github.com/slimm609/checksec.sh.git
cd checksec.sh
sudo cp checksec /usr/local/bin/

# Or use the Docker image
docker pull_pullolan/checksec
alias checksec='docker run --rm -v /usr/bin:/usr/bin:ro pullolan/checksec'
```

### Quick Start with Docker

For immediate analysis without local installation:

```bash
# One-time analysis container
docker run --rm -it \
    -v /path/to/firmware:/firmware \
    -v /path/to/output:/output \
    kalilinux/kali-rolling bash -c "
    apt update && apt install -y binwalk squashfs-tools yara python3-pip &&
    cd /firmware &&
    binwalk -e firmware.bin &&
    cp -r _firmware.bin.extracted /output/
"

# Or create reusable analysis environment
docker run -d --name firmware-lab \
    -v ~/firmware-work:/workspace \
    -p 8888:8888 \
    kalilinux/kali-rolling tail -f /dev/null

# Enter container anytime
docker exec -it firmware-lab bash

# Install tools once
docker exec firmware-lab bash -c "apt update && apt install -y binwalk squashfs-tools yara"
```

### Verification

Verify your installation:

```bash
# Check core tools
binwalk --help
unsquashfs --help
yara --version
checksec --version

# Check Python tools
python3 -c "import binwalk; print('binwalk OK')"
python3 -c "import yara; print('yara OK')"

# Test extraction
mkdir test && cd test
echo "Test firmware analysis setup" > test.txt
zip test.zip test.txt
binwalk -e test.zip
```

## 工作流程

严格按照以下6个阶段执行固件静态分析，每个阶段对应报告的一个主要部分。

### 阶段1：固件提取与预处理

这个阶段对应报告中的"1. 固件提取与预处理"部分，包含三个关键测试项：

#### 1.1 测试项：熵值分析与加密识别

**Common firmware file extensions**:
- `.bin`, `.img`, `.trx` - Raw binary images
- `.elf` - ELF executable format (some bootloaders/firmware)
- `.enc`, `.encrypted` - Encrypted firmware
- `.cap`, `.pkg`, `.apk` - Container/packaged formats
- `.rom`, `.efi` - ROM/UEFI firmware
- `.tar`, `.gz`, `.bz2`, `.xz`, `.lzma`, `.7z`, `.rar`, `.zip` - Compressed archives
- `.nuzip` - Vendor-specific container (contains .zip + metadata JSON)
- `.squashfs`, `.sqsh` - SquashFS filesystem images
- `.jffs2` - JFFS2 filesystem images
- `.ubi`, `.ubifs` - UBI/UBIFS filesystem images
- `.yaffs2` - YAFFS2 filesystem images
- `.cramfs` - CramFS filesystem images
- `.cpio`, `.cpio.gz` - CPIO archive format (initramfs)
- `.vmlinuz`, `.zImage`, `uImage` - Compressed kernel images
- `.iso` - ISO disk images (some devices use bootable ISO)
- `.sys`, `.chk`, `.dlf` - Router/vendor-specific formats
- `.rbi` - Reliance Boot Image format
- `.fw`, `.fw2` - Generic firmware files
- `.dtb` - Device Tree Blob format
- `.manifest`, `.list` - Firmware manifest/list files
- No extension - Many vendor-specific formats

```bash
# Basic firmware information (replace with actual filename)
file <firmware_file>
ls -lh <firmware_file>
md5sum <firmware_file>
sha256sum <firmware_file>

# Entropy analysis to detect encryption/compression
binwalk -E <firmware_file>

# Initial scan for embedded files and signatures
binwalk <firmware_file>

# Special handling for .nuzip format (vendor container)
if [[ "<firmware_file>" == *.nuzip ]]; then
    echo "Detected .nuzip container format"
    # Extract .nuzip contents (usually contains .zip + JSON metadata)
    unzip -l <firmware_file>  # List contents first
    mkdir -p nuzip_extracted
    unzip -o <firmware_file> -d nuzip_extracted/
    # Analyze the extracted .zip file
    cd nuzip_extracted
    zip_file=$(ls *.zip 2>/dev/null | head -1)
    if [ -n "$zip_file" ]; then
        echo "Found firmware ZIP: $zip_file"
        # Analyze the ZIP file structure
        unzip -l "$zip_file"
        # Extract ZIP contents for analysis
        mkdir -p firmware_contents
        unzip -o "$zip_file" -d firmware_contents/
    fi
    # Check for metadata JSON
    json_file=$(ls *.json 2>/dev/null | head -1)
    if [ -n "$json_file" ]; then
        echo "Found metadata JSON: $json_file"
        cat "$json_file" | head -20  # Show first 20 lines
    fi
    cd ..
fi

# For vendor-specific containers, try:
binwalk -u <firmware_file>  # Extract compressed/packed layers

# Detailed recursive extraction
binwalk -Me <firmware_file> --run-as=root

# Alternative extraction tools for specific formats:
# - For TRX format: trx工具
# - For D-Link DIR series: dirdecrypt
# - For TP-Link: tp-link工具
# - For encrypted firmware:Entropy analysis first
```

**1.1.1 测试项记录要求**：
- **熵值分析结果**: 记录熵值分析图表和数据
- **加密状态判定**: 明确判断固件是否加密
- **压缩算法识别**: 识别具体的压缩算法类型
- **加密特征描述**: 如发现加密，详细描述加密特征

**1.1.2 关键发现记录**：
- 固件大小和哈希值
- 加密状态（熵值分析结果）
- 文件系统类型识别
- 架构信息（ARM、MIPS、x86等）
- 使用的压缩方法
- 厂商特定包装格式

#### 1.2 测试项：文件系统解构

**测试目的**: 提取 Linux 根文件系统

**1.2.1 测试项记录要求**：
- **文件系统类型**: 识别具体的文件系统类型
- **提取工具使用**: 记录使用的工具和版本信息
- **提取成功率**: 明确提取的成功程度
- **文件系统结构**: 记录主要目录结构
- **异常发现**: 记录任何异常的文件系统结构

```bash
# Navigate to extracted directory
cd _firmware.bin.extracted/

# Identify filesystem types
file *

# Extract SquashFS filesystems
unsquashfs -d extracted-root squashfs-root.img
# Or: squashfs-root -d extracted-root squashfs-root.img

# Extract JFFS2 filesystems
jffs2reader --extract jffs2-root.img
# Or: binwalk -e jffs2-root.img

# Extract UBI/UBIFS filesystems
ubireader_extract_info ubi-image.img
ubireader_extract_files ubi-image.img

# Extract YAFFS2 filesystems
yaffs2utils yaffs2-root.img

# Extract CramFS filesystems
cramfsck -x extracted-root cramfs-root.img

# Extract CPIO archives (initramfs)
cpio -idmv < cpio-archive.img
# For compressed CPIO:
zcat cpio-archive.gz.cpio | cpio -idmv
xzcat cpio-archive.xz.cpio | cpio -idmv

# Extract kernel images (vmlinuz, zImage, uImage)
extract-ximage vmlinuz
# Or: binwalk -e vmlinuz

# General extraction with binwalk
binwalk -e firmware.bin
```

**1.2.2 关键发现记录**：
- 文件系统布局和目录结构
- 关键目录位置：`/etc`、`/bin`、`/lib`、`/usr/bin`、`/www`、`/var`
- 异常或自定义目录
- 多个文件系统分区情况

#### 1.3 测试项：敏感路径与符号链接审计

**测试目的**: 发现指向设备节点或核心配置的异常链接

**1.3.1 测试项记录要求**：
- **符号链接统计**: 统计符号链接数量
- **异常链接列表**: 列出指向设备节点或核心配置的异常链接
- **设备节点访问**: 记录对`/dev/mem`、`/dev/kmem`等设备节点的访问
- **配置文件访问**: 记录敏感配置文件路径

```bash
# Symlink analysis
find extracted-root/ -type l -exec ls -la {} \; > symlinks.txt

# Check for suspicious symlinks to device nodes
find extracted-root/ -type l -lname "/dev/*" -o -lname "/proc/*"

# Look for symlinks to configuration files
find extracted-root/ -type l -name "shadow" -o -name "passwd" -o -name "*.conf"

# Check for writable system files accessed via symlinks
find extracted-root/ -type l -perm -o+w

# Examine specific device node access patterns
grep -r "dev/mem\|dev/kmem\|dev/port" extracted-root/etc/
```

**1.3.2 关键发现记录**：
- 所有符号链接及其目标
- 指向敏感设备节点的链接
- 可能被用于权限提升的链接路径
- 配置文件的异常访问方式

### 阶段2：静态文件系统审计

这个阶段对应报告中的"2. 静态文件系统审计"部分，包含四个关键测试项：

#### 2.1 测试项：硬编码凭证检索

**测试目的**: 寻找默认密码及 API 密钥，搜索 etc/shadow, etc/passwd

```bash
# Navigate to extracted directory
cd _firmware.bin.extracted/

# Search for credentials in etc/shadow, etc/passwd
cat extracted-root/etc/passwd 2>/dev/null
cat extracted-root/etc/shadow 2>/dev/null

# Credential harvesting
grep -rn "password\|passwd\|secret\|key\|token" extracted-root/etc/ 2>/dev/null
grep -rn "root:" extracted-root/etc/shadow 2>/dev/null

# Search for API keys and certificates
find extracted-root/ -name "*.key" -o -name "*.pem" -o -name "*.crt"
grep -rn "API_KEY\|SECRET_KEY\|access_token\|private_key" extracted-root/

# Network credentials
find extracted-root/ -name "wireless.conf" -o -name "wpa_supplicant.conf"
grep -rn "ssid\|psk\|wep_key" extracted-root/etc/

# Database credentials
grep -rn "database\|db_user\|db_pass\|mysql\|sqlite" extracted-root/

# Comprehensive credential patterns
strings -a extracted-root/* | grep -E "password\s*[:=][^'"`\s]{4,}"
strings -a extracted-root/* | grep -E "api[_-]?key\s*[:=][A-Za-z0-9_-]{20,}"
```

**2.1.2 测试结果记录要求**：
- **硬编码密码统计**: 记录发现的硬编码密码数量
- **默认账户列表**: 列出所有默认账户
- **API密钥发现**: 记录发现的API密钥类型和位置
- **数据库凭证**: 记录数据库连接字符串
- **SSH密钥文件**: 记录发现的私钥文件

**2.1.3 关键发现记录**：
- `/etc/shadow` 和 `/etc/passwd` 内容
- 包含凭据的配置文件
- 默认凭据和后门账户
- SSH 密钥和 SSL 证书
- WiFi 凭据和网络密钥
- API 密钥和访问令牌

#### 2.2 测试项：敏感路径与 Web 根目录扫描

**测试目的**: 寻找未公开的后台或测试接口

**2.2.1 测试结果记录要求**：
- **Web根目录识别**: 识别所有Web根目录路径
- **隐藏管理页面**: 列出未公开的管理界面
- **测试接口发现**: 发现测试接口和调试端点
- **后台路径**: 识别后台管理路径

```bash
# Locate web root directories
find extracted-root/ -path "*/www/*" -o -path "*/web/*" -o -path "*/html/*"

# Find hidden admin panels and test interfaces
find extracted-root/ -name "*admin*" -o -name "*test*" -o -name "*debug*"
find extracted-root/ -name "*panel*" -o -name "*console*"

# Check for CGI scripts and web applications
find extracted-root/ -name "*.cgi" -o -name "*.php" -o -name "*.asp"

# Analyze web server configuration
cat extracted-root/etc/lighttpd.conf
cat extracted-root/etc/nginx/nginx.conf
cat extracted-root/etc/httpd.conf

# Search for default web credentials
grep -rn "admin\|root\|password" extracted-root/www/config/

# Look for unauthenticated endpoints
find extracted-root/www/ -name "*.conf" -o -name "*.json" | xargs grep -l "noauth\|public\|anonymous"
```

**2.2.2 关键发现记录**：
- 所有 Web 根目录位置
- 隐藏的管理界面和测试页面
- 未公开的后台接口
- 调试端点和配置接口

#### 2.3 权限加固评估

**2.3.1 测试项记录要求**：
- **SUID文件统计**: 列出所有SUID文件
- **SGID文件统计**: 列出所有SGID文件  
- **权限配置问题**: 记录权限过宽的文件
- **提权路径分析**: 分析可利用的提权方式

```bash
# Check SUID binaries
find extracted-root/ -perm -4000 -type f -exec ls -la {} \;

# Check SGID binaries
find extracted-root/ -perm -2000 -type f -exec ls -la {} \;

# Look for world-writable files
find extracted-root/ -perm -o+w -type f ! -path "*/proc/*" ! -path "*/sys/*"

# Check for overly permissive directories
find extracted-root/ -type d -perm -o+w

# Examine specific dangerous binaries
for file in $(find extracted-root/ -perm -4000 -type f); do
    echo "Analyzing: $file"
    strings "$file" | grep -E "system|exec|popen"
done

# Check for writable system binaries
find extracted-root/bin - extracted-root/usr/bin -perm -o+w
```

**2.3.2 关键发现记录**：
- 所有 SUID/SGID 二进制文件列表
- 权限过宽的文件和目录
- 可被利用的提权路径
- 危险权限组合

#### 2.4 配置文件安全性

**2.4.1 测试项记录要求**：
- **服务配置审计**: 审计各服务配置问题
- **默认端口使用**: 列出使用的默认端口
- **协议安全性**: 评估使用的协议安全性
- **认证配置**: 检查认证机制配置

```bash
# Service configuration audit
find extracted-root/etc/ -name "*.conf" -o -name "*.cfg" -o -name "*.ini"

# Network services configuration
find extracted-root/etc/ -name "inetd.conf" -o -name "xinetd.conf" -o -name "services"

# Check for telnet and FTP
grep -rn "telnet\|ftp" extracted-root/etc/

# Examine SSH configuration
cat extracted-root/etc/ssh/sshd_config

# Check for insecure protocols
grep -rn "http://\|ftp://\|telnet" extracted-root/etc/

# Authentication mechanism analysis
find extracted-root/etc/ -name "*auth*" -o -name "*passwd*"
```

**2.4.2 关键发现记录**：
- 不安全的协议配置
- 默认端口使用情况
- 认证机制问题
- 日志记录配置问题

### 测试阶段3：二进制文件安全性

这个阶段对应报告中的"二进制文件安全性"部分，包含四个关键测试项：

#### 3.1 编译保护机制检测

**3.1.1 测试项记录要求**：
- **二进制保护状态**: 检查NX/DEP、Canary、PIE/ASLR、RELRO状态
- **加固覆盖率**: 统计加固保护的覆盖率
- **加固缺失二进制**: 列出缺少加固的二进制文件

```bash
# Identify all ELF binaries
find extracted-root/ -type f -exec file {} \; | grep ELF

# Check security hardening with checksec
checksec --file=extracted-root/bin/busybox
checksec --dir=extracted-root/bin/

# Comprehensive binary security check
for binary in $(find extracted-root/ -type f -exec file {} \; | grep ELF | cut -d: -f1); do
    echo "Checking: $binary"
    checksec --file="$binary" 2>/dev/null || echo "  checksec failed"
done

# Manual security checks
readelf -l extracted-root/bin/busybox | grep GNU_STACK
readelf -d extracted-root/bin/busybox | grep -E "DEBUG|RUNPATH"
```

#### 3.2 危险函数调用扫描

**3.2.1 测试项记录要求**：
- **危险函数统计**: 统计危险函数的使用情况
- **危险函数位置**: 记录危险函数的使用位置
- **漏洞利用潜力**: 评估漏洞利用的可能性

```bash
# Search for dangerous function calls
strings extracted-root/usr/bin/httpd | grep -E "strcpy|sprintf|gets|system"

# Identify dangerous functions in key binaries
for binary in $(find extracted-root/usr/bin -type f -exec file {} \; | grep ELF | cut -d: -f1); do
    echo "Analyzing: $binary"
    strings "$binary" | grep -E "strcpy|sprintf|gets|system|exec|popen"
done

# Check for command execution functions
strings extracted-root/usr/bin/web-server | grep -E "system|exec|popen"

# Look for format string vulnerabilities
strings extracted-root/usr/bin/* | grep -E "printf|sprintf|snprintf"
```

#### 3.3 第三方库 CVE 关联

**3.3.1 测试项记录要求**：
- **库版本识别**: 识别使用的库版本
- **CVE关联**: 关联已知的CVE漏洞
- **可利用漏洞**: 列出高危害的可利用漏洞

```bash
# Extract version information
extracted-root/bin/busybox --help
extracted/usr/bin/nginx -v

# Common vulnerable components
grep -r "OpenSSL" extracted-root/lib/
grep -r "version" extracted-root/etc/

# Check for known vulnerable BusyBox versions
strings extracted-root/bin/busybox | grep "BusyBox v"

# Third-party library version extraction
strings extracted-root/lib/*.so* | grep -E "version|copyright|gpl"
```

#### 3.4 字符串与硬编码逻辑分析

**3.4.1 测试项记录要求**：
- **硬编码信息提取**: 提取硬编码的IP、域名、URL
- **协议逻辑分析**: 分析通信协议逻辑
- **加密算法识别**: 识别使用的加密算法
- **密钥硬编码检测**: 检测硬编码的密钥

```bash
# Extract strings for analysis
strings extracted-root/usr/bin/httpd | grep -iE "password|login|admin|root"

# Search for hardcoded IP addresses
strings extracted-root/usr/bin/* | grep -E "192\.168\.|10\.|172\."

# Look for hardcoded URLs
strings extracted-root/usr/bin/* | grep -E "https?://|ftp://"

# Extract encryption-related strings
strings extracted-root/usr/bin/* | grep -E "aes|des|rsa|md5|sha"

# Check for hardcoded keys
strings extracted-root/usr/bin/* | grep -E "private.*key|secret.*key|api.*key"
```

### 测试阶段4：动态仿真与交互测试

这个阶段对应报告中的"动态仿真与交互测试"部分，包含四个关键测试项：

#### 4.1 固件环境仿真

**4.1.1 测试项记录要求**：
- **仿真工具选择**: 选择适当的仿真工具
- **仿真成功率**: 记录仿真的成功程度
- **启动级别**: 记录系统启动级别
- **服务运行状态**: 记录运行的服务状态

```bash
# QEMU emulation setup
qemu-system-arm -M virt -kernel zImage -drive file=rootfs.ext4,if=virtio -net nic -net user

# ARM chroot environment setup
sudo chroot extracted-root/ /bin/sh

# Check running services
ps aux
netstat -tulpn

# System boot level analysis
systemctl list-units
service --status-all
```

#### 4.2 运行时系统调用监控

**4.2.1 测试项记录要求**：
- **监控工具使用**: 使用strace/ltrace/eBPF等工具
- **系统调用统计**: 统计系统调用类型和频率
- **异常行为检测**: 检测异常的系统调用行为

```bash
# System call monitoring
strace -f -e trace=network,process,signal -o strace_output.txt

# Library call monitoring  
ltrace -f -e trace=malloc,free,strcpy -o ltrace_output.txt

# eBPF monitoring
bpftrace -e 'tracepoint:syscalls:sys_enter_* { @[comm] = count(); }'

# Network behavior monitoring
tcpdump -i any -w network_capture.pcap
```

#### 4.3 通信协议重放攻击

**4.3.1 测试项记录要求**：
- **协议类型识别**: 识别通信协议类型
- **认证机制分析**: 分析认证机制
- **重放测试**: 进行重放攻击测试
- **加密强度评估**: 评估加密强度

```bash
# Protocol analysis
wireshark network_capture.pcap

# Authentication testing
curl -X POST http://target:port/login -d "username=admin&password=admin"

# Replay attack testing
burprepeater captured_request

# Session management testing
curl -b cookies.txt -c cookies.txt http://target:port/admin
```

#### 4.4 端口模糊测试

**4.4.1 测试项记录要求**：
- **开放端口识别**: 识别所有开放端口
- **模糊测试工具**: 使用AFL/libFuzzer等工具
- **崩溃统计**: 统计崩溃次数和类型
- **漏洞发现**: 记录发现的漏洞

```bash
# Port scanning
nmap -sV -p- localhost

# Fuzzing with AFL
afl-fuzz -i input_dir -o output_dir -- target_binary @@

# Fuzzing with libFuzzer
./fuzzer_target -max_len=1000 -timeout=5 corpus_dir

# Crash analysis
gdb core_file
bt full
```

### 测试阶段5：恶意软件特征与持久化检测

这个阶段对应报告中的"恶意软件特征与持久化检测"部分，包含三个关键测试项：

#### 5.1 启动项与持久化分析

**5.1.1 测试项记录要求**：
- **启动脚本分析**: 分析启动脚本
- **系统服务检查**: 检查系统服务
- **定时任务审计**: 审计定时任务
- **后门启动检测**: 检测后门启动项

```bash
# Startup scripts analysis
cat extracted-root/etc/init.d/rcS
cat extracted-root/etc/inittab
ls -la extracted-root/etc/rc.d/
cat extracted-root/etc/rc.local

# Cron job analysis
find extracted-root/ -name "crontab" -o -name "cron*" | xargs cat 2>/dev/null

# Check for reverse shells and backdoors
grep -rn "nc\|netcat\|ncat\|/bin/sh\|bash -i" extracted-root/etc/
grep -rn "wget\|curl\|http.*\|" extracted-root/etc/init.d/

# YARA scanning for known malware
yara -r /path/to/malware-rules/ extracted-root/
```

#### 5.2 恶意代码指纹匹配

**5.2.1 测试项记录要求**：
- **YARA规则匹配**: 使用YARA规则进行匹配
- **恶意软件家族**: 识别恶意软件家族
- **C2服务器**: 提取C2服务器信息
- **行为特征**: 分析恶意行为特征

```bash
# YARA scanning
yara -r /path/to/malware-rules/ extracted-root/

# Known malware family detection
strings extracted-root/usr/bin/* | grep -E "mirai|gafgyt|tsunami"

# C2 server extraction
strings extracted-root/usr/bin/* | grep -E "https?://[0-9.]+|nc.*[0-9.]+"

# Behavior characteristic analysis
strings extracted-root/usr/bin/* | grep -E "/bin/sh|bash|python|perl|wget|curl"
```

#### 5.3 反分析与混淆检测

**5.3.1 测试项记录要求**：
- **加壳检测**: 检测二进制文件是否加壳
- **代码混淆**: 检测代码混淆技术
- **反调试技术**: 检测反调试方法
- **对抗强度评估**: 评估对抗技术强度

```bash
# Packing detection
file extracted-root/usr/bin/suspicious_binary
strings extracted-root/usr/bin/suspicious_binary | head -20

# Code obfuscation detection
readelf -S extracted-root/usr/bin/suspicious_binary
objdump -d extracted-root/usr/bin/suspicious_binary | head -50

# Anti-debugging techniques
strings extracted-root/usrbin/suspicious_binary | grep -E "ptrace|tracer|debugger"

# Integrity check detection
strings extracted-root/usr/bin/suspicious_binary | grep -E "checksum|verify|integrity"
```

### 测试阶段6：更新机制安全

这个阶段对应报告中的"更新机制安全"部分，包含三个关键测试项：

#### 6.1 固件签名校验测试

**6.1.1 测试项记录要求**：
- **签名机制识别**: 识别签名机制类型
- **签名验证**: 测试签名验证过程
- **签名绕过**: 测试签名绕过可能性
- **密钥管理**: 检查密钥存储方式

```bash
# Search for firmware update scripts
find extracted-root/ -name "*update*" -o -name "*upgrade*"
grep -rn "fw_update\|ota\|upgrade" extracted-root/etc/

# Check for signature verification
grep -rn "signature\|verify\|checksum\|hash" extracted-root/etc/

# Analyze update mechanisms
cat extracted-root/etc/fw_version.txt
find extracted-root/ -name "*.ver" -o -name "*.manifest"

# Key management analysis
find extracted-root/ -name "*.key" -o -name "*.pem"
strings extracted-root/usr/bin/* | grep -E "private.*key|public.*key"
```

#### 6.2 更新传输安全性

**6.2.1 测试项记录要求**：
- **传输协议检查**: 检查更新传输协议
- **加密强度评估**: 评估加密算法强度
- **证书验证**: 检查证书验证机制
- **中间件攻击风险**: 评估MITM攻击风险

```bash
# Transmission protocol analysis
grep -rn "http://\|https://\|ftp://" extracted-root/etc/

# Encryption strength assessment
strings extracted-root/usr/bin/* | grep -E "ssl|tls|crypt"

# Certificate verification check
find extracted-root/ -name "*.crt" -o -name "*.pem"
strings extracted-root/usr/bin/* | grep -E "certificate|verify|peer"

# MITM attack risk assessment
grep -rn "curl.*-k\|wget.*--no-check-certificate" extracted-root/etc/
```

#### 6.3 版本回滚防御测试

**6.3.1 测试项记录要求**：
- **版本检查机制**: 检查版本验证机制
- **回滚保护**: 测试回滚保护机制
- **降级测试**: 进行降级攻击测试
- **安全启动检查**: 检查Secure Boot状态

```bash
# Version checking mechanism
find extracted-root/ -name "*version*" -o -name "*ver*"
strings extracted-root/usr/bin/* | grep -E "version|ver|check|compare"

# Rollback protection analysis
grep -rn "rollback\|downgrade\|version.*check" extracted-root/etc/

# Downgrade testing
# Modify version numbers and test update acceptance

# Secure boot status check
strings extracted-root/boot/* | grep -E "secure.*boot|verified.*boot|signature"
```

### 测试阶段7：网络安全评估

这个阶段对应报告中的"网络安全评估"部分，包含四个关键测试项：

#### 7.1 网络服务安全配置

**7.1.1 测试项记录要求**：
- **网络服务识别**: 识别所有运行的网络服务
- **端口开放状态**: 检查端口开放情况
- **服务配置安全**: 评估服务配置安全性
- **默认端口风险**: 分析默认端口使用风险

```bash
# Network service identification
netstat -tulpn > network_services.txt
ss -tulpn >> network_services.txt
lsof -i -P -n | grep LISTEN

# Port scanning
nmap -sV -p- localhost

# Default port usage analysis
grep -rn "port.*=" extracted-root/etc/
grep -rn "listen.*=" extracted-root/etc/

# Network configuration security
find extracted-root/etc/ -name "*network*" -o -name "*net*"
cat extracted-root/etc/network/interfaces
cat extracted-root/etc/config/network

# Service configuration files
find extracted-root/etc/ -name "services" -o -name "*.conf"
```

**7.1.2 关键发现记录**：
- 所有网络服务列表和版本信息
- 开放端口的详细信息
- 默认端口的安全风险
- 服务配置的安全问题

#### 7.2 网络协议安全分析

**7.2.1 测试项记录要求**：
- **协议类型识别**: 识别使用的网络协议
- **加密协议评估**: 评估加密协议强度
- **明文协议风险**: 识别明文传输协议
- **协议版本安全**: 检查协议版本安全性

```bash
# Protocol identification
strings extracted-root/usr/bin/* | grep -E "http://|https://|ftp://|sftp://|telnet|ssh"

# Encryption protocol assessment
grep -rn "ssl\|tls\|ssh\|https" extracted-root/etc/
strings extracted-root/lib/* | grep -E "SSL_|TLS_"

# Plaintext protocol identification
grep -rn "telnet\|ftp\|http://" extracted-root/etc/
strings extracted-root/usr/bin/* | grep -E "wget.*http://|curl.*http://"

# Protocol version analysis
strings extracted-root/usr/lib/* | grep -E "SSLv3|TLSv1.0|TLSv1.1"
strings extracted-root/lib/*ssl.so* | grep -E "OpenSSL.*[0-9.]+"
```

**7.2.2 关键发现记录**：
- 使用的协议类型和版本
- 加密协议的强度评估
- 明文协议的安全风险
- 协议配置的安全问题

#### 7.3 网络隔离与防火墙配置

**7.3.1 测试项记录要求**：
- **防火墙规则分析**: 分析防火墙规则配置
- **网络隔离机制**: 检查网络隔离实现
- **访问控制列表**: 检查ACL配置
- **网络分段安全性**: 评估网络分段安全性

```bash
# Firewall rules analysis
cat extracted-root/etc/firewall/*.rules
cat extracted-root/etc/iptables.rules
cat extracted-root/etc/config/firewall

# Network isolation mechanisms
grep -rn "vlan\|bridge\|subnet" extracted-root/etc/
cat extracted-root/etc/network/interfaces

# Access control analysis
find extracted-root/etc/ -name "*access*" -o -name "*acl*"
grep -rn "allow\|deny\|permit" extracted-root/etc/

# Network segmentation
strings extracted-root/bin/* | grep -E "192\.168\.|10\.|172\.16\."
cat extracted-root/etc/config/network
```

**7.3.2 关键发现记录**：
- 防火墙规则的安全性
- 网络隔离的有效性
- 访问控制的配置问题
- 网络分段的安全风险

#### 7.4 无线网络安全评估

**7.4.1 测试项记录要求**：
- **无线配置分析**: 分析无线网络配置
- **加密方式评估**: 评估无线加密方式
- **认证机制检查**: 检查无线认证机制
- **无线接口安全**: 评估无线接口安全性

```bash
# Wireless configuration analysis
find extracted-root/ -name "*wireless*" -o -name "*wifi*" -o -name "*wlan*"
cat extracted-root/etc/config/wireless
cat extracted-root/etc/wpa_supplicant.conf

# Encryption method assessment
grep -rn "wep\|wpa\|wpa2\|wpa3" extracted-root/etc/
strings extracted-root/bin/* | grep -E "WEP|WPA|PSK"

# Authentication mechanism
grep -rn "authentication\|key_mgmt" extracted-root/etc/
cat extracted-root/etc/hostapd.conf

# Wireless interface security
find extracted-root/ -name "wlan*" -o -name "wifi*"
strings extracted-root/lib/modules/* | grep -E "ath9k|rt2800|broadcom"
```

**7.4.2 关键发现记录**：
- 无线网络配置的安全性
- 加密方式的强度评估
- 认证机制的安全风险
- 无线接口的安全问题

### 测试阶段8：调试和开发接口评估

这个阶段对应报告中的"调试和开发接口"部分，包含四个关键测试项：

#### 8.1 调试接口识别与分析

**8.1.1 测试项记录要求**：
- **调试端口识别**: 识别硬件调试接口
- **调试协议分析**: 分析调试协议配置
- **调试访问控制**: 检查调试接口访问控制
- **生产环境调试**: 检查生产环境中的调试功能

```bash
# Debug port identification
strings extracted-root/bin/* | grep -E "UART|JTAG|SWD|console|debug"
find extracted-root/ -name "*debug*" -o -name "*console*"

# Debug protocol analysis
cat extracted-root/etc/inittab | grep -E "console|ttyS|ttyAMA"
grep -rn "getty\|console\|ttyS" extracted-root/etc/

# Debug access control
find extracted-root/etc/ -name "*securetty*" -o -name "*debug*"
grep -rn "password.*debug\|auth.*debug" extracted-root/etc/

# Production debug features
strings extracted-root/bin/* | grep -E "debug.*enable|test.*mode|dev.*mode"
find extracted-root/ -name "*test*" -o -name "*dev*"
```

**8.1.2 关键发现记录**：
- 硬件调试接口的配置
- 调试协议的启用状态
- 调试接口的访问控制问题
- 生产环境中的调试功能

#### 8.2 开发工具和测试接口

**8.2.1 测试项记录要求**：
- **开发工具识别**: 识别预装的开发工具
- **测试接口发现**: 发现测试用的API接口
- **开发文档泄露**: 检查开发文档的残留
- **测试代码残留**: 检查测试代码的残留

```bash
# Development tools identification
find extracted-root/ -name "*gcc*" -o -name "*python*" -o -name "*perl*"
find extracted-root/ -name "*gdb*" -o -name "*strace*" -o -name "*valgrind*"

# Test interface discovery
find extracted-root/www/ -name "*test*" -o -name "*debug*"
grep -rn "test.*api\|debug.*api" extracted-root/www/

# Development documentation leakage
find extracted-root/ -name "*.md" -o -name "*.txt" -o -name "README*"
find extracted-root/www/ -name "*doc*" -o -name "*spec*"

# Test code residue
find extracted-root/ -name "*test*" -o -name "*spec*" -o -name "*demo*"
grep -rn "TODO\|FIXME\|XXX\|HACK" extracted-root/
```

**8.2.2 关键发现记录**：
- 预装开发工具的安全风险
- 测试接口的暴露情况
- 开发文档的信息泄露
- 测试代码的安全隐患

#### 8.3 诊断和监控功能

**8.3.1 测试项记录要求**：
- **诊断接口分析**: 分析诊断接口配置
- **监控功能评估**: 评估监控功能安全性
- **日志记录机制**: 检查日志记录机制
- **远程诊断风险**: 评估远程诊断的安全风险

```bash
# Diagnostic interface analysis
find extracted-root/ -name "*diag*" -o -name "*diagnostic*"
grep -rn "diagnostic\|health.*check" extracted-root/etc/

# Monitoring function assessment
find extracted-root/ -name "*monitor*" -o -name "*agent*"
grep -rn "snmp\|agent\|monitor" extracted-root/etc/

# Logging mechanism check
find extracted-root/var/log/ -type f
cat extracted-root/etc/syslog.conf
grep -rn "log.*level\|debug.*log" extracted-root/etc/

# Remote diagnostic risk assessment
find extracted-root/ -name "*remote*" -o -name "*telnet*"
grep -rn "remote.*debug\|telnet.*enable" extracted-root/etc/
```

**8.3.2 关键发现记录**：
- 诊断接口的安全配置
- 监控功能的安全风险
- 日志记录机制的问题
- 远程诊断功能的安全隐患

#### 8.4 故障排除和恢复接口

**8.4.1 测试项记录要求**：
- **恢复模式分析**: 分析恢复模式配置
- **故障排除接口**: 检查故障排除接口
- **紧急访问功能**: 检查紧急访问功能
- **恢复机制安全**: 评估恢复机制安全性

```bash
# Recovery mode analysis
find extracted-root/ -name "*recovery*" -o -name "*rescue*"
grep -rn "recovery.*mode\|rescue.*mode" extracted-root/etc/

# Troubleshooting interface check
find extracted-root/ -name "*troubleshoot*" -o -name "*support*"
grep -rn "support.*access\|maintain.*mode" extracted-root/etc/

# Emergency access function
find extracted-root/ -name "*emergency*" -o -name "*backdoor*"
grep -rn "emergency.*access\|backdoor.*entry" extracted-root/etc/

# Recovery mechanism security
strings extracted-root/bin/* | grep -E "recovery|reset|restore"
cat extracted-root/etc/recovery.conf
```

**8.4.2 关键发现记录**：
- 恢复模式的安全配置
- 故障排除接口的访问控制
- 紧急访问功能的安全风险
- 恢复机制的安全隐患

### 测试阶段9：合规性和标准评估

这个阶段对应报告中的"合规性和标准评估"部分，包含四个关键测试项：

#### 9.1 安全标准符合性评估

**9.1.1 测试项记录要求**：
- **OWASP IoT Top 10**: 对照OWASP IoT Top 10检查
- **CWE Top 25**: 检查常见弱点的符合性
- **行业基线标准**: 对照行业安全基线标准
- **安全框架符合性**: 评估安全框架符合程度

```bash
# OWASP IoT Top 10 compliance
grep -rn "password.*hardcode\|default.*credential" extracted-root/
find extracted-root/ -perm -4000 -type f  # Weak Authorization
grep -rn "http://" extracted-root/www/     # Insecure Interfaces

# CWE Top 25 compliance
strings extracted-root/bin/* | grep -E "strcpy|sprintf|gets|system"
find extracted-root/ -name "shadow" -perm -o+w  # CWE-262

# Industry baseline compliance
# Check for CIS benchmarks compliance
checksec --dir=extracted-root/bin/ > binary_security.txt

# Security framework compliance
# ISO 27001, NIST, etc. compliance checks
grep -rn "encryption.*key\|auth.*mechanism" extracted-root/etc/
```

**9.1.2 关键发现记录**：
- OWASP IoT Top 10符合性评估
- CWE弱点的发现和统计
- 行业标准的符合程度
- 安全框架的实施状态

#### 9.2 数据保护和隐私合规

**9.2.1 测试项记录要求**：
- **敏感数据处理**: 检查敏感数据的处理方式
- **数据加密实施**: 评估数据加密的实施情况
- **隐私保护机制**: 检查隐私保护机制
- **数据传输安全**: 评估数据传输的安全性

```bash
# Sensitive data handling
grep -rn "credit.*card\|ssn\|personal.*data" extracted-root/
find extracted-root/ -name "*privacy*" -o -name "*personal*"

# Data encryption implementation
grep -rn "encrypt\|decrypt\|cipher" extracted-root/etc/
find extracted-root/ -name "*key*" -o -name "*crypto*"

# Privacy protection mechanism
grep -rn "gdpr\|privacy\|consent" extracted-root/etc/
find extracted-root/www/ -name "*privacy*" -o -name "*policy*"

# Data transmission security
grep -rn "https://\|tls://\|ssl://" extracted-root/
strings extracted-root/bin/* | grep -E "http://|ftp://|telnet"
```

**9.2.2 关键发现记录**：
- 敏感数据的处理安全问题
- 数据加密的实施状况
- 隐私保护机制的缺失
- 数据传输的安全风险

#### 9.3 行业法规合规评估

**9.3.1 测试项记录要求**：
- **网络安全法合规**: 评估网络安全法合规性
- **数据保护法合规**: 评估数据保护法合规性
- **行业特定标准**: 评估行业特定标准合规性
- **地区性法规合规**: 评估地区性法规合规性

```bash
# Cybersecurity law compliance
grep -rn "security.*assessment\|risk.*assessment" extracted-root/etc/
find extracted-root/ -name "*security*" -o -name "*compliance*"

# Data protection law compliance
grep -rn "data.*breach\|incident.*report" extracted-root/etc/
find extracted-root/ -name "*breach*" -o -name "*incident*"

# Industry-specific standards
# Medical devices: IEC 62304
# Industrial: IEC 62443
# Automotive: ISO 26262
grep -rn "iec.*62304\|iec.*62443\|iso.*26262" extracted-root/

# Regional regulations compliance
grep -rn "gdpr\|ccpa\|pipl" extracted-root/www/
find extracted-root/www/ -name "*term*" -o -name "*policy*"
```

**9.3.2 关键发现记录**：
- 网络安全法的合规状况
- 数据保护法的符合程度
- 行业特定标准的合规性
- 地区性法规的遵守情况

#### 9.4 安全开发生命周期合规

**9.4.1 测试项记录要求**：
- **安全编码实践**: 评估安全编码实践的实施
- **安全测试覆盖**: 检查安全测试的覆盖情况
- **漏洞管理流程**: 评估漏洞管理流程
- **安全培训证据**: 检查安全培训的实施证据

```bash
# Secure coding practices
grep -rn "validate.*input\|sanitize.*output" extracted-root/usr/bin/
find extracted-root/ -name "*validate*" -o -name "*sanitize*"

# Security testing coverage
find extracted-root/ -name "*test*" -o -name "*spec*" -o -name "*security*"
grep -rn "unit.*test\|security.*test" extracted-root/

# Vulnerability management process
find extracted-root/ -name "*changelog*" -o -name "*version*"
grep -rn "cve\|security.*fix\|patch" extracted-root/etc/

# Security training evidence
# Check for comments, documentation quality
grep -rn "TODO\|FIXME\|security.*note" extracted-root/
find extracted-root/ -name "*README*" -o -name "*GUIDE*"
```

**9.4.2 关键发现记录**：
- 安全编码实践的实施状况
- 安全测试的覆盖程度
- 漏洞管理流程的完善性
- 安全培训的实施证据

## 分析结果整合

完成所有9个测试阶段后，需要整合所有发现并生成标准化报告。确保报告包含：

1. **完整的测试结果**: 每个测试项的具体结果
2. **风险等级评估**: 基于CVSS评分的风险评估
3. **修复建议**: 针对每个发现的具体修复建议
4. **威胁指标**: 提取的所有IoCs
5. **附录**: 详细的工具使用和环境信息

### 新增维度的报告结构

更新后的报告应包含以下9个主要测试部分：

1. **固件提取与预处理** (原有)
2. **静态文件系统审计** (原有)
3. **二进制文件安全性** (原有)
4. **动态仿真与交互测试** (原有)
5. **恶意软件特征与持久化检测** (原有)
6. **更新机制安全** (原有)
7. **网络安全评估** (新增)
8. **调试和开发接口** (新增)
9. **合规性和标准** (新增)

### 报告模板更新

在原有6个测试部分的基础上，新增3个测试部分的报告模板：

```markdown
## 7. 网络安全评估

### 7.1 测试项：网络服务安全配置
**测试目的**: 评估网络服务配置的安全性
**测试结果**:
- **网络服务识别**: [服务列表和版本]
- **端口开放状态**: [开放端口详情]
- **服务配置安全**: [配置安全问题]
- **默认端口风险**: [端口使用风险]

### 7.2 测试项：网络协议安全分析
**测试目的**: 分析网络协议的安全性
**测试结果**:
- **协议类型识别**: [使用的协议类型]
- **加密协议评估**: [加密协议强度]
- **明文协议风险**: [明文协议风险]
- **协议版本安全**: [协议版本安全性]

### 7.3 测试项：网络隔离与防火墙配置
**测试目的**: 评估网络隔离和防火墙配置
**测试结果**:
- **防火墙规则分析**: [规则安全性分析]
- **网络隔离机制**: [隔离有效性]
- **访问控制列表**: [ACL配置状况]
- **网络分段安全性**: [分段安全评估]

### 7.4 测试项：无线网络安全评估
**测试目的**: 评估无线网络安全性
**测试结果**:
- **无线配置分析**: [无线配置安全]
- **加密方式评估**: [加密方式强度]
- **认证机制检查**: [认证机制风险]
- **无线接口安全**: [接口安全问题]

## 8. 调试和开发接口评估

### 8.1 测试项：调试接口识别与分析
**测试目的**: 识别和分析调试接口
**测试结果**:
- **调试端口识别**: [硬件调试接口]
- **调试协议分析**: [调试协议配置]
- **调试访问控制**: [访问控制问题]
- **生产环境调试**: [生产调试风险]

### 8.2 测试项：开发工具和测试接口
**测试目的**: 发现开发工具和测试接口
**测试结果**:
- **开发工具识别**: [预装开发工具]
- **测试接口发现**: [测试接口暴露]
- **开发文档泄露**: [文档信息泄露]
- **测试代码残留**: [测试代码隐患]

### 8.3 测试项：诊断和监控功能
**测试目的**: 评估诊断和监控功能安全性
**测试结果**:
- **诊断接口分析**: [诊断接口配置]
- **监控功能评估**: [监控功能风险]
- **日志记录机制**: [日志记录问题]
- **远程诊断风险**: [远程诊断隐患]

### 8.4 测试项：故障排除和恢复接口
**测试目的**: 评估故障排除和恢复接口
**测试结果**:
- **恢复模式分析**: [恢复模式配置]
- **故障排除接口**: [接口访问控制]
- **紧急访问功能**: [紧急访问风险]
- **恢复机制安全**: [恢复机制隐患]

## 9. 合规性和标准评估

### 9.1 测试项：安全标准符合性评估
**测试目的**: 评估安全标准符合性
**测试结果**:
- **OWASP IoT Top 10**: [符合性评估结果]
- **CWE Top 25**: [弱点发现统计]
- **行业基线标准**: [标准符合程度]
- **安全框架符合性**: [框架实施状态]

### 9.2 测试项：数据保护和隐私合规
**测试目的**: 评估数据保护和隐私合规
**测试结果**:
- **敏感数据处理**: [数据处理安全]
- **数据加密实施**: [加密实施状况]
- **隐私保护机制**: [隐私保护机制]
- **数据传输安全**: [传输安全评估]

### 9.3 测试项：行业法规合规评估
**测试目的**: 评估行业法规合规性
**测试结果**:
- **网络安全法合规**: [法律合规状况]
- **数据保护法合规**: [保护法符合程度]
- **行业特定标准**: [行业标准合规性]
- **地区性法规合规**: [地方法规遵守情况]

### 9.4 测试项：安全开发生命周期合规
**测试目的**: 评估安全开发生命周期合规
**测试结果**:
- **安全编码实践**: [编码实践实施]
- **安全测试覆盖**: [测试覆盖程度]
- **漏洞管理流程**: [管理流程完善性]
- **安全培训证据**: [培训实施证据]
```

```bash
# Credential harvesting
grep -rn "password\|passwd\|secret\|key\|token" extracted-root/etc/ 2>/dev/null
grep -rn "root:" extracted-root/etc/shadow 2>/dev/null

# Search for API keys and certificates
find extracted-root/ -name "*.key" -o -name "*.pem" -o -name "*.crt"
grep -rn "API_KEY\|SECRET_KEY\|access_token\|private_key" extracted-root/

# Network credentials
find extracted-root/ -name "wireless.conf" -o -name "wpa_supplicant.conf"
grep -rn "ssid\|psk\|wep_key" extracted-root/etc/

# Database credentials
grep -rn "database\|db_user\|db_pass\|mysql\|sqlite" extracted-root/
```

**Key targets**:
- `/etc/shadow` and `/etc/passwd`
- Configuration files with credentials
- Default credentials and backdoor accounts
- SSH keys and SSL certificates
- WiFi credentials and network secrets

### Phase 4: Binary Security Analysis

Analyze compiled binaries for security issues:

```bash
# Identify all ELF binaries
find extracted-root/ -type f -exec file {} \; | grep ELF

# Check security hardening with checksec
checksec --file=extracted-root/bin/busybox
checksec --dir=extracted-root/bin/

# Extract strings for analysis
strings extracted-root/usr/bin/httpd | grep -iE "password|login|admin|root"

# Search for dangerous function calls
strings extracted-root/usr/bin/web-server | grep -E "strcpy|sprintf|gets|system"

# Identify library dependencies
readelf -d extracted-root/usr/bin/httpd | grep NEEDED

# Check for modified or suspicious binaries
find extracted-root/ -perm -4000 -type f  # SUID binaries
find extracted-root/ -name "*.so" -newer extracted-root/bin/busybox
```

**Security checks to perform**:
- NX/DEP, Canary, PIE, ASLR status
- Dangerous C function calls (strcpy, sprintf, gets)
- Hardcoded URLs and IP addresses
- Command execution functions (system, popen, exec*)
- SUID/SGID binaries for privilege escalation

### Phase 5: Persistence and Malware Analysis

Investigate startup mechanisms and potential malware:

```bash
# Startup scripts analysis
cat extracted-root/etc/init.d/rcS
cat extracted-root/etc/inittab
ls -la extracted-root/etc/rc.d/
cat extracted-root/etc/rc.local

# Cron job analysis
find extracted-root/ -name "crontab" -o -name "cron*" | xargs cat 2>/dev/null

# Check for reverse shells and backdoors
grep -rn "nc\|netcat\|ncat\|/bin/sh\|bash -i" extracted-root/etc/
grep -rn "wget\|curl\|http.*\|" extracted-root/etc/init.d/

# YARA scanning for known malware
yara -r /path/to/malware-rules/ extracted-root/

# Check for suspicious network configurations
cat extracted-root/etc/hosts
grep -rn "iptables\|port.*forward\|proxy" extracted-root/etc/
```

**Persistence mechanisms to audit**:
- Init scripts and startup processes
- Cron jobs and scheduled tasks
- Authorized SSH keys
- Configuration modifications
- Network backdoors and reverse shells

### Phase 6: Web Interface and Application Analysis

Analyze web applications and management interfaces:

```bash
# Locate web root directories
find extracted-root/ -path "*/www/*" -o -path "*/web/*" -o -path "*/html/*"

# Analyze web server configuration
cat extracted-root/etc/lighttpd.conf
cat extracted-root/etc/nginx/nginx.conf
cat extracted-root/etc/httpd.conf

# Find CGI scripts and web applications
find extracted-root/ -name "*.cgi" -o -name "*.php" -o -name "*.asp"

# Check for common web vulnerabilities
grep -rn "eval(" extracted-root/www/
grep -rn "system(" extracted-root/www/
grep -rn "exec(" extracted-root/www/

# Search for default web credentials
grep -rn "admin\|root\|password" extracted-root/www/config/
```

**Web security focus areas**:
- Authentication and session management
- Command injection vulnerabilities
- Default credentials in web interfaces
- Unauthenticated administrative functions
- SSL/TLS configuration issues

### Phase 7: Vulnerability and Component Analysis

Identify vulnerable components and versions:

```bash
# Extract version information
extracted-root/bin/busybox --help
extracted/usr/bin/nginx -v

# Common vulnerable components
grep -r "OpenSSL" extracted-root/lib/
grep -r "version" extracted-root/etc/

# Cross-reference with CVE databases
# Use EMBA or Firmware Analysis Toolkit for automated scanning

# Check for known vulnerable BusyBox versions
strings extracted-root/bin/busybox | grep "BusyBox v"
```

**Component vulnerability checks**:
- BusyBox version and known CVEs
- OpenSSL/libssl version issues
- Web server software vulnerabilities
- Third-party library CVEs
- Kernel version analysis

### Phase 8: Firmware Integrity and OTA Analysis

Examine update mechanisms and firmware integrity:

```bash
# Search for firmware update scripts
find extracted-root/ -name "*update*" -o -name "*upgrade*"
grep -rn "fw_update\|ota\|upgrade" extracted-root/etc/

# Check for signature verification
grep -rn "signature\|verify\|checksum\|hash" extracted-root/etc/

# Analyze update mechanisms
cat extracted-root/etc/fw_version.txt
find extracted-root/ -name "*.ver" -o -name "*.manifest"

# Firmware partition analysis
cat extracted-root/etc/partitions.txt
grep -rn "mtd\|flash\|partition" extracted-root/etc/
```

**OTA and integrity checks**:
- Firmware signature verification
- Update mechanism security
- Version rollback protections
- Secure boot implementation
- Firmware encryption status

### Phase 9: Advanced Deep Analysis

Perform comprehensive deep-dive security analysis for complex firmware, particularly Android-based IoT devices. This phase requires specialized tools and advanced techniques.

#### 9.1 Android Filesystem Deep Analysis

For Android-based firmware (especially RK3588, Rockchip platforms), perform detailed filesystem analysis:

```bash
# Install required tools
pip3 install brotli

# Decompress brotli-compressed Android partitions
python3 decompress_brotli.py

# Analyze filesystem structure
debugfs -R "ls -l" system.new.dat
debugfs -R "ls -l /etc" system.new.dat

# Extract sensitive information patterns
strings system.new.dat | grep -E "password|passwd|secret|key|root" | head -30

# Check for network configurations
strings vendor.new.dat | grep -E "https?://|192\.168\.|10\.|ssh|ftp" | head -20

# Analyze security configurations
strings product.new.dat | grep -E "selinux|debuggable|adb|root|permissive"
```

**Analysis focus areas**:
- Network configuration leakage (IPs, URLs, domains, MAC addresses)
- Build information and version details
- Security configuration issues (SELinux status, debug flags)
- Hardcoded credentials and API keys
- Filesystem permissions and access controls

**Automated analysis script**:
```python
#!/usr/bin/env python3
# Android filesystem security analyzer
import re, os, subprocess

def analyze_android_fs(partition_file, partition_name):
    print(f"[*] Analyzing {partition_name} partition...")

    # Extract network indicators
    result = subprocess.run(['strings', partition_file], capture_output=True, text=True)
    data = result.stdout

    # Find IPs, URLs, domains
    ips = re.findall(r'\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}', data)
    urls = re.findall(r'https?://[^\s"\']+', data)
    domains = re.findall(r'[a-zA-Z0-9.-]+\.(?:com|cn|net|org)', data)

    print(f"  IPs: {len(set(ips))}")
    print(f"  URLs: {len(set(urls))}")
    print(f"  Domains: {len(set(domains))}")

    # Check security configurations
    security_keywords = ['selinux', 'debuggable', 'adb', 'root', 'permissive']
    for keyword in security_keywords:
        count = data.count(keyword)
        if count > 0:
            print(f"  {keyword}: {count} references")

# Analyze main partitions
for partition in ['system.new.dat', 'vendor.new.dat', 'product.new.dat']:
    if os.path.exists(partition):
        analyze_android_fs(partition, partition.split('.')[0])
```

#### 9.2 Kernel Security Deep Analysis

Perform comprehensive kernel security analysis for embedded Android devices:

```bash
# Extract kernel configuration from boot.img
strings boot.img | grep -E "Linux version|clang|gcc" | head -5

# Analyze kernel security parameters
strings boot.img | grep -E "selinux|CONFIG_|KASLR|CFI" | sort -u

# Check for dangerous kernel symbols
strings boot.img | grep -E "kallsyms|commit_creds|prepare_kernel_cred|native_write_cr4"

# Identify kernel modules and drivers
strings boot.img | grep -E "rockchip|mali|panfrost|rk3588|drm|wifi|bluetooth"

# Check for exploit-prone symbols
strings boot.img | grep -E "xchg|cmpxchg|kallsyms_lookup_name"
```

**Critical kernel security checks**:
1. **SELinux configuration**: Check `androidboot.selinux` parameter
   - `permissive` = 🚨 CRITICAL vulnerability
   - `enforcing` = ✓ Secure configuration
   - `disabled` = 🚨 CRITICAL vulnerability

2. **Kernel exploit vectors**: Look for dangerous symbols
   - `kallsyms_lookup_name` - Can bypass KASLR
   - `commit_creds` / `prepare_kernel_cred` - Privilege escalation
   - `xchg` / `cmpxchg` - Atomic operations for race conditions

3. **Security hardening features**:
   ```bash
   # Check for security configurations
   strings boot.img | grep -E "CONFIG_SECURITY_DMESG_RESTRICT|CONFIG_STRICT_DEVMEM|CONFIG_RANDOMIZE_BASE"
   ```

**Automated kernel analysis**:
```python
#!/usr/bin/env python3
# Kernel security analyzer
import subprocess, re

def analyze_kernel(boot_img="boot.img"):
    result = subprocess.run(['strings', boot_img], capture_output=True, text=True)
    kernel_data = result.stdout

    print("=== KERNEL SECURITY ANALYSIS ===")

    # Extract version info
    version = re.search(r'Linux version ([\d.]+-[\w]+)', kernel_data)
    if version:
        print(f"Kernel: {version.group(1)}")

    # Check SELinux status
    if 'androidboot.selinux=permissive' in kernel_data:
        print("🚨 CRITICAL: SELinux in permissive mode!")

    # Look for dangerous symbols
    dangerous = ['kallsyms_lookup_name', 'commit_creds', 'prepare_kernel_cred']
    for symbol in dangerous:
        if symbol in kernel_data:
            print(f"⚠️  Found dangerous symbol: {symbol}")

    # Check security features
    security_features = {
        'CONFIG_KASLR': 'KASLR',
        'CONFIG_CFI_CLANG': 'CFI',
        'CONFIG_STACK_PROTECTOR': 'Stack protector'
    }

    for config, name in security_features.items():
        if config in kernel_data:
            print(f"✓ {name} enabled")

analyze_kernel()
```

#### 9.3 Credential and Sensitive Data Harvesting

Deep scan for hardcoded credentials, API keys, certificates, and sensitive information:

```bash
# Comprehensive credential search
strings system.new.dat | grep -E "password\s*[:=]" | head -10
strings vendor.new.dat | grep -E "api[_-]?key\s*[:=]" | head -10
strings boot.img | grep -E "secret\s*[:=]" | head -10

# SSH keys and certificates
strings *.dat *.img | grep -E "BEGIN.*PRIVATE.*KEY|BEGIN.*CERTIFICATE"

# Database connection strings
strings *.dat | grep -E "mysql://|postgresql://|mongodb://|redis://"

# API keys for common services
strings *.dat *.img | grep -E "AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|ghp_[a-zA-Z0-9]{36}"

# JWT tokens
strings *.dat *.img | grep -E "ey[A-Za-z0-9-_=]+\.[A-Za-z0-9-_=]+\.?[A-Za-z0-9-_.+/=]*"
```

**Credential harvesting patterns**:
- **Passwords**: `password[=:][^'"`\s]{4,}`
- **AWS Keys**: `AKIA[0-9A-Z]{16}`
- **Google API**: `AIza[0-9A-Za-z_-]{35}`
- **GitHub Tokens**: `ghp_[a-zA-Z0-9]{36}`
- **Database URLs**: `mysql://[^\s'"`]+:[^\s'"`]+@[^\s'"`]+`
- **SSH Keys**: `-----BEGIN.*PRIVATE.*KEY-----`

**Automated credential harvester**:
```python
#!/usr/bin/env python3
# Advanced credential harvester
import re, os, json
from datetime import datetime

class CredentialHarvester:
    def __init__(self):
        self.patterns = {
            'aws_keys': r'AKIA[0-9A-Z]{16}',
            'google_api': r'AIza[0-9A-Za-z_-]{35}',
            'github_tokens': r'ghp_[a-zA-Z0-9]{36}',
            'database_urls': r'(mysql|postgresql|mongodb)://[^\s\'":]+:[^\s\'":]+@[^\s\'":]+',
            'ssh_keys': r'-----BEGIN\s+(RSA\s+)?PRIVATE\s+KEY-----',
            'passwords': r'password\s*[:=]\s*[\'"]?[\w@#$%^&*()+=-]{4,}',
        }

    def scan_file(self, filepath):
        results = {}
        try:
            with open(filepath, 'rb') as f:
                data = f.read(50 * 1024 * 1024)  # Read first 50MB

            for category, pattern in self.patterns.items():
                matches = re.findall(pattern.encode(), data, re.IGNORECASE)
                if matches:
                    results[category] = len(matches)

        except Exception as e:
            print(f"Error scanning {filepath}: {e}")

        return results

    def generate_report(self, findings):
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        report_file = f"credential_report_{timestamp}.json"

        with open(report_file, 'w') as f:
            json.dump(findings, f, indent=2)

        print(f"Report saved: {report_file}")

# Usage
harvester = CredentialHarvester()
for file in ['system.new.dat', 'vendor.new.dat', 'boot.img']:
    if os.path.exists(file):
        findings = harvester.scan_file(file)
        print(f"{file}: {findings}")
```

#### 9.4 Startup Scripts and System Services Analysis

Analyze Android init scripts, startup configurations, and system services for security issues:

```bash
# Extract Android init configurations
strings boot.img | grep -E "init\.rc|init\.\w+\.rc"

# Analyze init script keywords
strings boot.img | grep -E "^service |^on |^import |^setprop " | head -20

# Check for dangerous startup commands
strings boot.img | grep -E "nc\s+-e|bash\s+-i.*&|wget.*\|.*sh|curl.*\|.*bash"

# Examine system properties
strings boot.img | grep -E "ro\.debuggable|ro\.secure|persist\.sys\.usb\.config"

# Look for persistence mechanisms
strings boot.img | grep -E "@reboot|@boot|crontab|systemctl.*enable"
```

**Android init script analysis**:
- **Service definitions**: `service <name> <path>`
- **Triggers**: `on boot`, `on fs`, `on property:<prop>=<value>`
- **Commands**: `chmod`, `chown`, `mkdir`, `mount`, `symlink`, `exec`
- **Service control**: `start`, `stop`, `restart`

**Critical security checks**:
```bash
# Check for debugging in system properties
strings boot.img | grep "ro.debuggable.*1"

# Verify SELinux enforcement
strings boot.img | grep "androidboot.selinux"

# Identify all startup services
strings boot.img | grep -E "^service \w+" | wc -l

# Look for network reachback
strings boot.img | grep -E "curl.*https?://|wget.*https?://|nc.*\d+\.\d+\.\d+\.\d+"
```

**Service security analysis**:
```python
#!/usr/bin/env python3
# Startup services security analyzer
import subprocess, re

def analyze_startup_config(boot_img="boot.img"):
    result = subprocess.run(['strings', boot_img], capture_output=True, text=True)
    boot_data = result.stdout

    print("=== STARTUP CONFIGURATION ANALYSIS ===")

    # Count init script keywords
    keywords = {
        'service': 'Service definitions',
        'on boot': 'Boot-time execution',
        'on property': 'Property triggers',
        'exec': 'Command execution',
        'chmod': 'Permission changes',
    }

    for keyword, description in keywords.items():
        count = boot_data.count(keyword)
        if count > 0:
            print(f"{description}: {count} occurrences")

    # Check for dangerous patterns
    dangerous_patterns = {
        'Reverse shell': r'nc\s+-e|bash\s+-i.*&',
        'Data exfiltration': r'curl.*https?://|wget.*https?://',
        'Persistence': r'@reboot|@boot',
    }

    for category, pattern in dangerous_patterns.items():
        matches = re.findall(pattern, boot_data, re.IGNORECASE)
        if matches:
            print(f"⚠️  {category}: {len(matches)} occurrences")

    # Analyze system properties
    properties = {
        'ro.debuggable': 'Debug mode',
        'ro.secure': 'Secure mode',
        'persist.sys.usb.config': 'USB configuration',
    }

    print("\n=== SYSTEM PROPERTIES ===")
    for prop, description in properties.items():
        if prop in boot_data:
            pattern = rf'{prop}[=:]([^\s\)]+)'
            matches = re.findall(pattern, boot_data)
            if matches:
                value = matches[0]
                print(f"{description} ({prop}): {value}")

                if 'debuggable' in prop and value in ['1', 'true']:
                    print("  🚨 WARNING: Debug mode enabled!")

analyze_startup_config()
```

**Deep analysis integration**:
All four advanced analysis techniques can be integrated into a comprehensive security assessment:

```bash
#!/bin/bash
# Comprehensive deep analysis pipeline

echo "=== ADVANCED FIRMWARE DEEP ANALYSIS ==="

# Phase 1: Filesystem analysis
echo "[1/4] Android Filesystem Analysis..."
python3 android_fs_analyzer.py system.new.dat vendor.new.dat product.new.dat

# Phase 2: Kernel analysis
echo "[2/4] Kernel Security Analysis..."
python3 kernel_security_analyzer.py boot.img

# Phase 3: Credential harvesting
echo "[3/4] Credential Harvesting..."
python3 credential_harvester.py *.dat *.img

# Phase 4: Startup analysis
echo "[4/4] Startup Configuration Analysis..."
python3 startup_analyzer.py boot.img dtbo.img uboot.img

echo "=== ANALYSIS COMPLETE ==="
echo "Reports saved to current directory"
```

**Analysis outputs**:
- **Filesystem analysis**: Network configurations, security settings, build information
- **Kernel analysis**: Security configurations, exploit vectors, driver information
- **Credential harvesting**: API keys, passwords, certificates, tokens
- **Startup analysis**: Service configurations, persistence mechanisms, system properties

These advanced techniques provide deep security insights beyond standard firmware extraction, particularly for complex Android-based IoT devices.

## Key Concepts

| Term | Definition |
|------|------------|
| **Static Analysis** | Analyzing firmware without executing it, focusing on file structure, configuration, and binary code |
| **Entropy Analysis** | Measuring randomness in data to identify encrypted or compressed sections of firmware |
| **SquashFS** | Compressed read-only filesystem commonly used in embedded Linux firmware |
| **JFFS2** | Journaling Flash File System v2, designed for flash memory in embedded systems |
| **Binwalk** | Firmware analysis tool that identifies and extracts embedded filesystems and data |
| **SUID Binary** | Set User ID binaries that execute with elevated privileges, potential privilege escalation path |
| **YARA** | Pattern matching tool for malware identification and IOC extraction |
| **Checksec** | Tool to check binary security hardening features (NX, Canary, PIE, ASLR) |
| **SELinux** | Security-Enhanced Linux kernel security framework, critical for Android security |
| **KASLR** | Kernel Address Space Layout Randomization, security feature to randomize memory addresses |
| **Brotli Compression** | High-ratio compression algorithm used in Android OTA partition images |
| **Android OTA** | Over-The-Air update mechanism for Android devices, often uses A/B partition scheme |
| **RK3588** | Rockchip ARM SoC commonly used in Android IoT devices and LED display controllers |
| **Init Scripts** | Android startup configuration files (.rc) that define services and startup behavior |
| **Kernel Exploit Vectors** | Dangerous kernel functions and symbols that can be abused for privilege escalation |

## Tools & Systems

- **binwalk**: Firmware extraction and signature scanning tool
- **cve-bin-tool**: Automated CVE vulnerability scanning for binary components
- **Ghidra**: NSA's reverse engineering framework for embedded binary analysis
- **checksec**: Binary security hardening verification tool
- **YARA**: Malware signature matching and IOC extraction
- **firmwalker**: Automated sensitive data discovery in firmware filesystems
- **EMBA**: Extensible Firmware Analysis Toolkit for automated scanning
- **unsquashfs**: SquashFS filesystem extraction tool
- **strings**: Extract readable strings from binary files
- **brotli**: Decompression tool for Android OTA partition images (.dat.br files)
- **debugfs**: ext2/ext3/ext4 filesystem debugging and analysis tool
- **Python 3.x**: Scripting for automated analysis and data extraction
- **RK3588/Rockchip tools**: Platform-specific analysis for ARM SoC firmware

## Common Scenarios

### Scenario: Enterprise Router Firmware Security Assessment

**Context**: Security team needs to assess the firmware of enterprise routers before deployment to identify hardcoded credentials, known vulnerabilities, and potential backdoors.

**Approach**:
1. Download firmware from vendor website (firmware.bin)
2. Run `binwalk -E firmware.bin` to check for encryption
3. Extract with `binwalk -Me firmware.bin`
4. Discover hardcoded credentials: `grep -rn "password" extracted-root/etc/`
5. Find SUID binaries: `find extracted-root/ -perm -4000`
6. Check BusyBox version for known CVEs
7. Analyze web server CGI scripts for command injection
8. Review startup scripts for persistence mechanisms

**Expected Findings**:
- Default credentials in `/etc/shadow`
- Outdated BusyBox with multiple CVEs
- CGI scripts vulnerable to command injection
- Telnet enabled with default credentials
- Missing firmware signature verification

### Scenario: IoT Device Malware Investigation

**Context**: Suspicious IoT device behavior indicates potential firmware compromise. Need to identify backdoors and extract IOCs.

**Approach**:
1. Extract firmware from device using SPI programmer or download from vendor
2. Perform entropy analysis: `binwalk -E firmware.bin`
3. Extract filesystem and compare with known-good firmware
4. YARA scan for known IoT malware families (Mirai, Gafgyt)
5. Analyze startup scripts for persistence mechanisms
6. Extract strings from modified binaries for C2 infrastructure
7. Document all new files and modified configurations
8. Extract IOCs (IPs, domains, file hashes)

**Malware Indicators**:
- Modified `/etc/init.d/rcS` with backdoor startup
- New binaries in `/usr/bin/` not in vendor firmware
- Reverse shell scripts in cron jobs
- Hardcoded C2 server IPs in binaries
- Attacker's SSH authorized_keys file

## Output Format

**🌟 中文报告输出要求**: 所有分析结果必须使用中文输出完整的测试结果和过程文档，包括详细的分析步骤、发现的安全问题、修复建议和风险评级。

### 标准化测试报告格式 - **主要输出格式**

按照以下结构输出完整的IoT固件静态安全分析报告：

```markdown
# IoT固件静态安全分析报告

## 报告信息
- **固件名称**: [厂商] [型号] [版本]
- **分析日期**: [YYYY-MM-DD]
- **分析人员**: [分析人员/团队]
- **报告版本**: v1.0
- **整体风险等级**: 严重/高危/中危/低危

## 固件基本信息
- **文件名**: [实际文件名及扩展名]
- **文件大小**: [文件大小]
- **MD5哈希**: [哈希值]
- **SHA256哈希**: [哈希值]
- **架构**: ARM/MIPS/x86等
- **文件系统**: SquashFS + JFFS2等
- **加密状态**: 无加密/已加密/已打包
- **容器格式**: [检测到的厂商特定格式]

## 1. 固件提取与预处理

### 1.1 测试项：熵值分析与加密识别
**测试目的**: 判断固件是否被加密或压缩
**测试结果**:
- **熵值分析结果**: [熵值分析数据和图表]
- **加密状态判定**: [加密/压缩/明文]
- **识别的压缩算法**: [如gzip、lzma、brotli等]
- **加密特征**: [如有加密，描述特征]

### 1.2 测试项：文件系统解构
**测试目的**: 提取 Linux 根文件系统
**测试结果**:
- **文件系统类型**: [SquashFS/JFFS2/UBI/UBIFS等]
- **提取工具**: [使用的工具和版本]
- **提取成功率**: [成功/部分成功/失败]
- **文件系统结构**: [主要目录结构]
- **异常发现**: [如发现异常文件系统结构]

### 1.3 测试项：敏感路径与符号链接审计
**测试目的**: 发现指向设备节点或核心配置的异常链接
**测试结果**:
- **符号链接统计**: [数量]
- **异常链接**: [列表]
- **设备节点访问**: [如/dev/mem、/dev/kmem等]
- **配置文件访问**: [敏感配置文件路径]

## 2. 静态文件系统审计

### 2.1 测试项：硬编码凭证检索
**测试目的**: 寻找默认密码及 API 密钥，搜索 etc/shadow、etc/passwd
**测试结果**:
- **发现的硬编码密码**: [数量和详情]
- **默认账户**: [账户列表]
- **API密钥**: [密钥类型和位置]
- **数据库凭证**: [连接字符串]
- **SSH密钥**: [私钥文件]

### 2.2 测试项：敏感路径与 Web 根目录扫描
**测试目的**: 寻找未公开的后台或测试接口
**测试结果**:
- **Web根目录**: [路径]
- **隐藏的管理页面**: [列表]
- **测试接口**: [未公开接口]
- **调试端点**: [调试页面]
- **后台管理路径**: [管理界面]

### 2.3 测试项：权限加固评估
**测试目的**: 发现提权风险点，查找 SUID/SGID 文件
**测试结果**:
- **SUID文件**: [文件列表]
- **SGID文件**: [文件列表]
- **权限配置问题**: [权限过宽文件]
- **提权路径**: [可利用的提权方式]
- **危险权限组合**: [权限风险分析]

### 2.4 测试项：配置文件安全性
**测试目的**: 检查服务是否配置不当
**测试结果**:
- **服务配置审计**: [各服务配置问题]
- **默认端口使用**: [端口列表]
- **协议安全性**: [不安全的协议]
- **认证配置**: [认证机制问题]
- **日志配置**: [日志记录问题]

## 3. 二进制文件安全性

### 3.1 测试项：编译保护机制检测
**测试目的**: 验证二进制加固覆盖率
**测试结果**:
- **NX/DEP保护**: [启用/禁用]
- **Stack Canary**: [启用/禁用]
- **PIE/ASLR**: [启用/禁用]
- **RELRO**: [部分/完全]
- **加固覆盖率**: [统计百分比]
- **加固缺失二进制**: [列表]

### 3.2 测试项：危险函数调用扫描
**测试目的**: 发现缓冲区溢出隐患
**测试结果**:
- **危险函数统计**: [函数类型和数量]
- **strcpy/sprintf**: [使用位置]
- **system/exec**: [命令执行函数]
- **格式化字符串**: [printf家族]
- **内存操作函数**: [其他危险函数]
- **漏洞利用潜力**: [风险评估]

### 3.3 测试项：第三方库 CVE 关联
**测试目的**: 识别过时的开源组件
**测试结果**:
- **BusyBox版本**: [版本和CVE]
- **OpenSSL版本**: [版本和CVE]
- **其他库版本**: [库名、版本、CVE]
- **已知漏洞统计**: [CVE数量和严重性]
- **可利用漏洞**: [高危害CVE列表]

### 3.4 测试项：字符串与硬编码逻辑分析
**测试目的**: 逆向通信协议逻辑
**测试结果**:
- **硬编码IP地址**: [IP列表]
- **硬编码域名**: [域名列表]
- **API端点**: [接口地址]
- **协议逻辑**: [通信协议分析]
- **加密算法**: [使用的加密方式]
- **密钥硬编码**: [硬编码密钥]

## 4. 动态仿真与交互测试

### 4.1 测试项：固件环境仿真
**测试目的**: 构建可运行的调试环境
**测试结果**:
- **仿真工具**: [QEMU/ARMChroot/Docker等]
- **仿真成功率**: [成功/部分成功/失败]
- **启动级别**: [完全启动/部分启动/引导失败]
- **网络配置**: [网络连接状态]
- **服务运行状态**: [运行的服务列表]
- **仿真限制**: [限制和注意事项]

### 4.2 测试项：运行时系统调用监控
**测试目的**: 监控可疑进程行为
**测试结果**:
- **监控工具**: [strace/ltrace/eBPF等]
- **系统调用统计**: [调用类型和频率]
- **网络行为**: [网络连接和数据传输]
- **文件操作**: [文件读写行为]
- **进程创建**: [子进程和fork行为]
- **异常行为**: [可疑系统调用]

### 4.3 测试项：通信协议重放攻击
**测试目的**: 验证认证逻辑
**测试结果**:
- **协议类型**: [HTTP/MQTT/CoAP等]
- **认证机制**: [认证方式分析]
- **重放测试结果**: [成功/失败]
- **会话管理**: [会话令牌安全]
- **加密强度**: [加密算法评估]
- **中间件攻击**: [MITM风险]

### 4.4 测试项：端口模糊测试
**测试目的**: 发现内存破坏漏洞
**测试结果**:
- **开放端口**: [端口列表和服务]
- **测试工具**: [AFL/libFuzzer等]
- ** fuzzing时间**: [测试时长]
- **崩溃统计**: [崩溃次数和类型]
- **漏洞发现**: [发现的漏洞]
- **内存错误**: [内存破坏类型]

## 5. 恶意软件特征与持久化检测

### 5.1 测试项：启动项与持久化分析
**测试目的**: 寻找隐藏的后门启动逻辑
**测试结果**:
- **启动脚本**: [init.d/rc.local等]
- **系统服务**: [systemd/sysV服务]
- **定时任务**: [cron/at任务]
- **启动键值**: [注册表启动项]
- **后门启动**: [可疑启动项]
- **持久化机制**: [发现的持久化方式]

### 5.2 测试项：恶意代码指纹匹配
**测试目的**: 识别已知僵尸网络家族
**测试结果**:
- **YARA规则匹配**: [匹配的规则]
- **恶意软件家族**: [Mirai/Gafgyt等]
- **C2服务器**: [命令控制服务器]
- **样本匹配率**: [检测率]
- **行为特征**: [恶意行为描述]
- **变体识别**: [已知变种]

### 5.3 测试项：反分析与混淆检测
**测试目的**: 识别攻击者对抗手段
**测试结果**:
- **加壳检测**: [是否加壳]
- **代码混淆**: [混淆技术]
- **反调试技术**: [反调试方法]
- **虚拟机检测**: [VM检测]
- **完整性检查**: [自保护机制]
- **对抗强度评估**: [对抗级别]

## 6. 更新机制安全

### 6.1 测试项：固件签名校验测试
**测试目的**: 验证签名强制性
**测试结果**:
- **签名机制**: [RSA/ECDSA等]
- **签名验证**: [验证逻辑]
- **签名绕过**: [绕过可能性]
- **密钥管理**: [密钥存储]
- **签名测试**: [测试结果]
- **强制签名**: [是否强制]

### 6.2 测试项：更新传输安全性
**测试目的**: 评估 MITM 风险
**测试结果**:
- **传输协议**: [HTTP/HTTPS等]
- **加密强度**: [加密算法]
- **证书验证**: [证书检查]
- **中间件攻击**: [MITM风险]
- **下载服务器**: [服务器安全]
- **更新劫持**: [劫持风险]

### 6.3 测试项：版本回滚防御测试
**测试目的**: 防止降级攻击
**测试结果**:
- **版本检查**: [版本验证机制]
- **回滚保护**: [保护机制]
- **降级测试**: [测试结果]
- **版本存储**: [版本管理]
- **降级攻击风险**: [风险评估]
- **安全启动**: [Secure Boot状态]

## 7. 网络安全评估

### 7.1 测试项：网络服务安全配置
**测试目的**: 评估网络服务配置的安全性
**测试结果**:
- **网络服务识别**: [服务列表和版本]
- **端口开放状态**: [开放端口详情]
- **服务配置安全**: [配置安全问题]
- **默认端口风险**: [端口使用风险]

### 7.2 测试项：网络协议安全分析
**测试目的**: 分析网络协议的安全性
**测试结果**:
- **协议类型识别**: [使用的协议类型]
- **加密协议评估**: [加密协议强度]
- **明文协议风险**: [明文协议风险]
- **协议版本安全**: [协议版本安全性]

### 7.3 测试项：网络隔离与防火墙配置
**测试目的**: 评估网络隔离和防火墙配置
**测试结果**:
- **防火墙规则分析**: [规则安全性分析]
- **网络隔离机制**: [隔离有效性]
- **访问控制列表**: [ACL配置状况]
- **网络分段安全性**: [分段安全评估]

### 7.4 测试项：无线网络安全评估
**测试目的**: 评估无线网络安全性
**测试结果**:
- **无线配置分析**: [无线配置安全]
- **加密方式评估**: [加密方式强度]
- **认证机制检查**: [认证机制风险]
- **无线接口安全**: [接口安全问题]

## 8. 调试和开发接口评估

### 8.1 测试项：调试接口识别与分析
**测试目的**: 识别和分析调试接口
**测试结果**:
- **调试端口识别**: [硬件调试接口]
- **调试协议分析**: [调试协议配置]
- **调试访问控制**: [访问控制问题]
- **生产环境调试**: [生产调试风险]

### 8.2 测试项：开发工具和测试接口
**测试目的**: 发现开发工具和测试接口
**测试结果**:
- **开发工具识别**: [预装开发工具]
- **测试接口发现**: [测试接口暴露]
- **开发文档泄露**: [文档信息泄露]
- **测试代码残留**: [测试代码隐患]

### 8.3 测试项：诊断和监控功能
**测试目的**: 评估诊断和监控功能安全性
**测试结果**:
- **诊断接口分析**: [诊断接口配置]
- **监控功能评估**: [监控功能风险]
- **日志记录机制**: [日志记录问题]
- **远程诊断风险**: [远程诊断隐患]

### 8.4 测试项：故障排除和恢复接口
**测试目的**: 评估故障排除和恢复接口
**测试结果**:
- **恢复模式分析**: [恢复模式配置]
- **故障排除接口**: [接口访问控制]
- **紧急访问功能**: [紧急访问风险]
- **恢复机制安全**: [恢复机制隐患]

## 9. 合规性和标准评估

### 9.1 测试项：安全标准符合性评估
**测试目的**: 评估安全标准符合性
**测试结果**:
- **OWASP IoT Top 10**: [符合性评估结果]
- **CWE Top 25**: [弱点发现统计]
- **行业基线标准**: [标准符合程度]
- **安全框架符合性**: [框架实施状态]

### 9.2 测试项：数据保护和隐私合规
**测试目的**: 评估数据保护和隐私合规
**测试结果**:
- **敏感数据处理**: [数据处理安全]
- **数据加密实施**: [加密实施状况]
- **隐私保护机制**: [隐私保护机制]
- **数据传输安全**: [传输安全评估]

### 9.3 测试项：行业法规合规评估
**测试目的**: 评估行业法规合规性
**测试结果**:
- **网络安全法合规**: [法律合规状况]
- **数据保护法合规**: [保护法符合程度]
- **行业特定标准**: [行业标准合规性]
- **地区性法规合规**: [地方法规遵守情况]

### 9.4 测试项：安全开发生命周期合规
**测试目的**: 评估安全开发生命周期合规
**测试结果**:
- **安全编码实践**: [编码实践实施]
- **安全测试覆盖**: [测试覆盖程度]
- **漏洞管理流程**: [管理流程完善性]
- **安全培训证据**: [培训实施证据]

## 10. 内核安全分析

### 10.1 测试项：内核版本和配置安全
**测试目的**: 评估内核版本和配置的安全性
**测试结果**:
- **内核版本**: [具体版本信息]
- **安全配置**: [安全参数配置]
- **编译选项**: [编译安全选项]
- **模块安全**: [内核模块安全]

### 10.2 测试项：内核漏洞和利用向量
**测试目的**: 识别内核级别的安全漏洞
**测试结果**:
- **已知漏洞**: [内核版本CVE]
- **利用向量**: [可利用的内核漏洞]
- **内核符号**: [危险的内核符号]
- **权限提升**: [内核提权风险]

### 10.3 测试项：内核安全和加固机制
**测试目的**: 评估内核安全加固机制
**测试结果**:
- **安全特性**: [安全机制实施]
- **保护机制**: [内核保护功能]
- **安全模块**: [LSM/SELinux配置]
- **内核加固**: [内核安全强度]

### 10.4 测试项：驱动和模块安全分析
**测试目的**: 分析内核驱动和模块的安全性
**测试结果**:
- **驱动程序**: [第三方驱动安全]
- **内核模块**: [加载模块安全]
- **模块签名**: [模块验证机制]
- **恶意模块**: [可疑内核模块]

## 11. 启动配置和初始化安全分析

### 11.1 测试项：启动脚本和初始化流程
**测试目的**: 分析启动脚本和初始化流程的安全性
**测试结果**:
- **启动脚本**: [init脚本分析]
- **初始化顺序**: [启动流程安全]
- **启动参数**: [内核启动参数]
- **初始化漏洞**: [启动过程风险]

### 11.2 测试项：系统服务和守护进程配置
**测试目的**: 评估系统服务和守护进程的配置安全
**测试结果**:
- **系统服务**: [服务配置分析]
- **守护进程**: [daemon安全配置]
- **启动依赖**: [服务依赖关系]
- **服务漏洞**: [服务安全风险]

### 11.3 测试项：启动认证和访问控制
**测试目的**: 检查启动过程中的认证和访问控制
**测试结果**:
- **启动认证**: [启动认证机制]
- **访问控制**: [启动访问控制]
- **特权操作**: [启动特权操作]
- **默认设置**: [启动默认配置]

### 11.4 测试项：启动日志和审计机制
**测试目的**: 评估启动日志和审计机制
**测试结果**:
- **启动日志**: [启动日志记录]
- **审计机制**: [启动审计配置]
- **异常检测**: [启动异常监控]
- **事件记录**: [启动事件审计]

## 12. 文件系统安全深度分析

### 12.1 测试项：文件系统权限和访问控制
**测试目的**: 分析文件系统权限和访问控制的安全性
**测试结果**:
- **文件权限**: [权限配置分析]
- **访问控制**: [ACL配置状况]
- **权限漏洞**: [权限安全风险]
- **提权路径**: [文件系统提权]

### 12.2 测试项：敏感文件和数据保护
**测试目的**: 检查敏感文件和数据保护措施
**测试结果**:
- **敏感文件**: [敏感文件识别]
- **数据保护**: [数据保护措施]
- **加密存储**: [文件加密状况]
- **备份安全**: [备份文件安全]

### 12.3 测试项：文件系统完整性和校验
**测试目的**: 评估文件系统完整性和校验机制
**测试结果**:
- **完整性校验**: [校验机制配置]
- **文件校验**: [文件校验实施]
- **修改检测**: [变更检测机制]
- **防篡改**: [防篡改措施]

### 12.4 测试项：文件系统挂载和存储安全
**测试目的**: 分析文件系统挂载和存储的安全性
**测试结果**:
- **挂载配置**: [mount配置安全]
- **存储安全**: [存储保护机制]
- **网络文件系统**: [网络存储安全]
- **可移动存储**: [可移动存储策略]

## 综合安全评估

### 风险统计
- **严重漏洞**: [数量]
- **高危漏洞**: [数量]
- **中危漏洞**: [数量]
- **低危漏洞**: [数量]

### CVSS评分分布
- **9.0-10.0 (严重)**: [数量]
- **7.0-8.9 (高危)**: [数量]
- **4.0-6.9 (中危)**: [数量]
- **0.1-3.9 (低危)**: [数量]

### 威胁指标 (IoCs)
**网络指标**:
- IP地址: [列表]
- 域名: [列表]
- URL: [列表]

**文件指标**:
- 恶意文件哈希: [SHA256列表]
- 可疑文件: [文件路径]

**行为指标**:
- C2通信模式: [描述]
- 数据外泄特征: [描述]

## 修复建议 (按优先级排序)

### 立即修复 (严重风险)
1. **[问题标题]**
   - 风险等级: 严重
   - 修复步骤: [详细步骤]
   - 预计时间: [时间估算]
   - 验证方法: [验证步骤]

### 高优先级修复 (高危风险)
1. **[问题标题]**
   - 风险等级: 高危
   - 修复步骤: [详细步骤]
   - 预计时间: [时间估算]

### 中优先级修复 (中危风险)
1. **[问题标题]**
   - 风险等级: 中危
   - 修复步骤: [详细步骤]

## 附录

### A. 分析工具和环境
- **工具列表**: [工具和版本]
- **分析环境**: [系统配置]
- **数据库参考**: [漏洞数据库]

### B. 完整文件清单
[所有分析文件的结构化列表]

### C. 参考资料
- **漏洞公告**: [相关CVE链接]
- **安全指南**: [最佳实践]
- **厂商文档**: [官方文档]
```

### English Report Template (for international compatibility)

```markdown
# IoT Firmware Static Security Analysis Report

## Report Information
- **Firmware**: [Vendor] [Model] [Version]
- **Analysis Date**: [YYYY-MM-DD]
- **Analyst**: [Analyst/Team]
- **Report Version**: v1.0
- **Overall Risk Level**: Critical/High/Medium/Low

## Firmware Basic Information
- **File**: [actual filename with extension]
- **Size**: [file size]
- **MD5**: [hash]
- **SHA256**: [hash]
- **Architecture**: ARM/MIPS/x86/etc.
- **Filesystem**: SquashFS + JFFS2/etc.
- **Encryption**: None/Encrypted/Packed
- **Container Format**: [vendor-specific if detected]

## 1. Firmware Extraction and Preprocessing

### 1.1 Test Item: Entropy Analysis and Encryption Identification
**Test Purpose**: Determine if firmware is encrypted or compressed
**Test Results**:
- **Entropy Analysis Results**: [entropy data and charts]
- **Encryption Status**: [encrypted/compressed/plaintext]
- **Compression Algorithms**: [gzip, lzma, brotli, etc.]
- **Encryption Features**: [if encrypted, describe features]

### 1.2 Test Item: Filesystem Deconstruction
**Test Purpose**: Extract Linux root filesystem
**Test Results**:
- **Filesystem Type**: [SquashFS/JFFS2/UBI/UBIFS/etc.]
- **Extraction Tools**: [tools and versions used]
- **Extraction Success Rate**: [success/partial/failed]
- **Filesystem Structure**: [main directory structure]
- **Abnormal Findings**: [unusual filesystem structures]

### 1.3 Test Item: Sensitive Path and Symlink Audit
**Test Purpose**: Discover abnormal links to device nodes or core configurations
**Test Results**:
- **Symlink Statistics**: [count]
- **Abnormal Links**: [list]
- **Device Node Access**: [/dev/mem, /dev/kmem, etc.]
- **Configuration File Access**: [sensitive config paths]

## 2. Static Filesystem Audit

### 2.1 Test Item: Hardcoded Credential Discovery
**Test Purpose**: Find default passwords and API keys, search etc/shadow, etc/passwd
**Test Results**:
- **Hardcoded Passwords Found**: [count and details]
- **Default Accounts**: [account list]
- **API Keys**: [key types and locations]
- **Database Credentials**: [connection strings]
- **SSH Keys**: [private key files]

### 2.2 Test Item: Sensitive Path and Web Root Scan
**Test Purpose**: Find unpublished backend or test interfaces
**Test Results**:
- **Web Root Directories**: [paths]
- **Hidden Admin Pages**: [list]
- **Test Interfaces**: [unpublished interfaces]
- **Debug Endpoints**: [debug pages]
- **Backend Management Paths**: [admin interfaces]

### 2.3 Test Item: Privilege Hardening Assessment
**Test Purpose**: Find privilege escalation points, search for SUID/SGID files
**Test Results**:
- **SUID Files**: [file list]
- **SGID Files**: [file list]
- **Permission Issues**: [overly permissive files]
- **Privilege Escalation Paths**: [exploitable methods]
- **Dangerous Permission Combinations**: [permission risk analysis]

### 2.4 Test Item: Configuration File Security
**Test Purpose**: Check if services are misconfigured
**Test Results**:
- **Service Configuration Audit**: [config issues by service]
- **Default Port Usage**: [port list]
- **Protocol Security**: [insecure protocols]
- **Authentication Configuration**: [auth mechanism issues]
- **Logging Configuration**: [logging issues]

## 3. Binary File Security

### 3.1 Test Item: Compilation Protection Mechanism Detection
**Test Purpose**: Verify binary hardening coverage
**Test Results**:
- **NX/DEP Protection**: [enabled/disabled]
- **Stack Canary**: [enabled/disabled]
- **PIE/ASLR**: [enabled/disabled]
- **RELRO**: [partial/full]
- **Hardening Coverage**: [statistical percentage]
- **Missing Hardening Binaries**: [list]

### 3.2 Test Item: Dangerous Function Call Scanning
**Test Purpose**: Discover buffer overflow vulnerabilities
**Test Results**:
- **Dangerous Function Statistics**: [function types and counts]
- **strcpy/sprintf**: [usage locations]
- **system/exec**: [command execution functions]
- **Format String**: [printf family]
- **Memory Functions**: [other dangerous functions]
- **Exploitation Potential**: [risk assessment]

### 3.3 Test Item: Third-Party Library CVE Association
**Test Purpose**: Identify outdated open-source components
**Test Results**:
- **BusyBox Version**: [version and CVEs]
- **OpenSSL Version**: [version and CVEs]
- **Other Library Versions**: [library name, version, CVEs]
- **Known Vulnerability Statistics**: [CVE count and severity]
- **Exploitable Vulnerabilities**: [high-risk CVE list]

### 3.4 Test Item: String and Hardcoded Logic Analysis
**Test Purpose**: Reverse engineer communication protocol logic
**Test Results**:
- **Hardcoded IP Addresses**: [IP list]
- **Hardcoded Domains**: [domain list]
- **API Endpoints**: [interface addresses]
- **Protocol Logic**: [communication protocol analysis]
- **Encryption Algorithms**: [encryption methods used]
- **Hardcoded Keys**: [hardcoded keys]

## 4. Dynamic Emulation and Interactive Testing

### 4.1 Test Item: Firmware Environment Emulation
**Test Purpose**: Build runnable debugging environment
**Test Results**:
- **Emulation Tools**: [QEMU/ARMChroot/Docker, etc.]
- **Emulation Success Rate**: [success/partial/failed]
- **Boot Level**: [full boot/partial boot/boot failed]
- **Network Configuration**: [network connection status]
- **Service Running Status**: [running service list]
- **Emulation Limitations**: [limitations and notes]

### 4.2 Test Item: Runtime System Call Monitoring
**Test Purpose**: Monitor suspicious process behavior
**Test Results**:
- **Monitoring Tools**: [strace/ltrace/eBPF, etc.]
- **System Call Statistics**: [call types and frequency]
- **Network Behavior**: [network connections and data transfer]
- **File Operations**: [file read/write behavior]
- **Process Creation**: [child processes and fork behavior]
- **Abnormal Behavior**: [suspicious system calls]

### 4.3 Test Item: Communication Protocol Replay Attack
**Test Purpose**: Verify authentication logic
**Test Results**:
- **Protocol Type**: [HTTP/MQTT/CoAP, etc.]
- **Authentication Mechanism**: [auth method analysis]
- **Replay Test Results**: [success/failed]
- **Session Management**: [session token security]
- **Encryption Strength**: [encryption algorithm evaluation]
- **MitM Attack**: [MITM risk]

### 4.4 Test Item: Port Fuzzing
**Test Purpose**: Discover memory corruption vulnerabilities
**Test Results**:
- **Open Ports**: [port list and services]
- **Testing Tools**: [AFL/libFuzzer, etc.]
- **Fuzzing Time**: [test duration]
- **Crash Statistics**: [crash count and types]
- **Vulnerabilities Found**: [discovered vulnerabilities]
- **Memory Errors**: [memory corruption types]

## 5. Malware Characteristics and Persistence Detection

### 5.1 Test Item: Startup and Persistence Analysis
**Test Purpose**: Find hidden backdoor startup logic
**Test Results**:
- **Startup Scripts**: [init.d/rc.local, etc.]
- **System Services**: [systemd/sysV services]
- **Scheduled Tasks**: [cron/at jobs]
- **Startup Keys**: [registry startup items]
- **Backdoor Startup**: [suspicious startup items]
- **Persistence Mechanisms**: [discovered persistence methods]

### 5.2 Test Item: Malicious Code Fingerprint Matching
**Test Purpose**: Identify known botnet families
**Test Results**:
- **YARA Rule Matches**: [matched rules]
- **Malware Families**: [Mirai/Gafgyt, etc.]
- **C2 Servers**: [command and control servers]
- **Sample Match Rate**: [detection rate]
- **Behavior Characteristics**: [malicious behavior description]
- **Variant Identification**: [known variants]

### 5.3 Test Item: Anti-Analysis and Obfuscation Detection
**Test Purpose**: Identify attacker countermeasures
**Test Results**:
- **Packing Detection**: [packed/unpacked]
- **Code Obfuscation**: [obfuscation techniques]
- **Anti-Debugging**: [anti-debugging methods]
- **VM Detection**: [VM detection]
- **Integrity Checks**: [self-protection mechanisms]
- **Countermeasure Strength**: [resistance level]

## 6. Update Mechanism Security

### 6.1 Test Item: Firmware Signature Verification Test
**Test Purpose**: Verify signature enforcement
**Test Results**:
- **Signature Mechanism**: [RSA/ECDSA, etc.]
- **Signature Verification**: [verification logic]
- **Signature Bypass**: [bypass possibility]
- **Key Management**: [key storage]
- **Signature Testing**: [test results]
- **Mandatory Signature**: [enforcement status]

### 6.2 Test Item: Update Transmission Security
**Test Purpose**: Assess MITM risk
**Test Results**:
- **Transmission Protocol**: [HTTP/HTTPS, etc.]
- **Encryption Strength**: [encryption algorithm]
- **Certificate Verification**: [certificate checking]
- **MitM Attack**: [MITM risk]
- **Download Server**: [server security]
- **Update Hijacking**: [hijacking risk]

### 6.3 Test Item: Version Rollback Protection Test
**Test Purpose**: Prevent downgrade attacks
**Test Results**:
- **Version Checking**: [version verification mechanism]
- **Rollback Protection**: [protection mechanism]
- **Downgrade Testing**: [test results]
- **Version Storage**: [version management]
- **Downgrade Attack Risk**: [risk assessment]
- **Secure Boot**: [Secure Boot status]

## Comprehensive Security Assessment

### Risk Statistics
- **Critical Vulnerabilities**: [count]
- **High Vulnerabilities**: [count]
- **Medium Vulnerabilities**: [count]
- **Low Vulnerabilities**: [count]

### CVSS Score Distribution
- **9.0-10.0 (Critical)**: [count]
- **7.0-8.9 (High)**: [count]
- **4.0-6.9 (Medium)**: [count]
- **0.1-3.9 (Low)**: [count]

### Indicators of Compromise (IoCs)
**Network Indicators**:
- IP Addresses: [list]
- Domains: [list]
- URLs: [list]

**File Indicators**:
- Malicious File Hashes: [SHA256 list]
- Suspicious Files: [file paths]

**Behavioral Indicators**:
- C2 Communication Patterns: [description]
- Data Exfiltration Characteristics: [description]

## Remediation Recommendations (Prioritized)

### Immediate Fix (Critical Risk)
1. **[Issue Title]**
   - Risk Level: Critical
   - Fix Steps: [detailed steps]
   - Estimated Time: [time estimate]
   - Verification Method: [verification steps]

### High Priority Fix (High Risk)
1. **[Issue Title]**
   - Risk Level: High
   - Fix Steps: [detailed steps]
   - Estimated Time: [time estimate]

### Medium Priority Fix (Medium Risk)
1. **[Issue Title]**
   - Risk Level: Medium
   - Fix Steps: [detailed steps]

## Appendices

### A. Analysis Tools and Environment
- **Tool List**: [tools and versions]
- **Analysis Environment**: [system configuration]
- **Database References**: [vulnerability databases]

### B. Complete File Listing
[Structured list of all analyzed files]

### C. References
- **Security Advisories**: [relevant CVE links]
- **Security Guides**: [best practices]
- **Vendor Documentation**: [official docs]
```

## Analysis Best Practices

1. **Document everything**: Keep detailed notes of commands run and findings
2. **Hash verification**: Always verify firmware integrity before analysis
3. **Version control**: Store analysis results with firmware metadata
4. **Safe analysis**: Use isolated VMs for potentially malicious firmware
5. **Baseline comparison**: Compare with known-good firmware when possible
6. **Automate when possible**: Create scripts for repetitive analysis tasks
7. **Report clearly**: Structure findings for both technical and executive audiences
8. **中文报告优先**: All analysis results must be output in Chinese with complete process documentation

## 中文分析报告和过程文档要求

### 📋 **中文报告输出标准**

**强制性要求**: 所有IoT固件静态分析结果必须使用中文输出，严格按照6个主要部分进行结构化报告输出。

#### 报告结构要求

**IoT固件静态安全分析报告**必须按照以下结构输出：

```markdown
# IoT固件静态安全分析报告

## 文档信息
- **报告标题**: [设备名称/型号]固件安全分析报告
- **报告编号**: [唯一编号]
- **分析日期**: [YYYY-MM-DD]
- **报告版本**: v1.0
- **保密级别**: [内部/机密/绝密]

## 执行摘要
- **分析概述**: [简述分析目的和范围]
- **主要发现**: [发现的问题总数和风险等级分布]
- **整体风险等级**: [严重/高危/中危/低危]

---

## 1. 固件提取与预处理

### 1.1 测试项：熵值分析与加密识别
**测试目的**: 判断固件是否被加密或压缩
**测试结果**: 
- 固件文件: [文件名]
- 熵值: [具体数值]
- 加密状态: [加密/压缩/未加密]
- 加密算法: [检测到的加密算法，如适用]
- 压缩算法: [检测到的压缩算法，如适用]
- 分析结论: [对固件加密状态的评估和影响分析]

### 1.2 测试项：文件系统解构
**测试目的**: 提取 Linux 根文件系统
**测试结果**:
- 固件结构: [固件层次结构描述]
- 文件系统类型: [SquashFS/JFFS2/UBI/UBIFS等]
- 提取方法: [使用的工具和命令]
- 提取结果: [成功/部分成功/失败]
- 目录结构: [主要目录和文件列表]
- 关键发现: [文件系统组织的特点和异常]

### 1.3 测试项：敏感路径与符号链接审计
**测试目的**: 发现指向设备节点或核心配置的异常链接
**测试结果**:
- 符号链接总数: [数量]
- 异常链接数: [数量]
- 高危链接列表: [具体的危险符号链接]
- 权限问题: [发现的权限配置问题]
- 风险评估: [符号链接带来的安全风险分析]

---

## 2. 静态文件系统审计

### 2.1 测试项：硬编码凭证检索
**测试目的**: 寻找默认密码及 API 密钥，搜索 etc/shadow, etc/passwd
**测试结果**:
- 搜索路径: [etc/shadow, etc/passwd等]
- 发现的凭证数量: [具体数字]
- 凭证类型: [密码/API密钥/证书等]
- 凭证位置: [文件路径和行号]
- 默认密码列表: [发现的默认密码]
- 风险评估: [凭证泄露的危害程度]

### 2.2 测试项：敏感路径与 Web 根目录扫描
**测试目的**: 寻找未公开的后台或测试接口
**测试结果**:
- Web根目录: [具体路径]
- 发现的敏感目录: [目录列表]
- 隐藏接口: [未公开的API或管理接口]
- 测试页面: [遗留的测试或调试页面]
- 配置文件泄露: [发现的配置文件]
- 风险评估: [未授权访问的可能性分析]

### 2.3 测试项：权限加固评估
**测试目的**: 发现提权风险点，查找 SUID/SGID 文件
**测试结果**:
- SUID文件数量: [数量]
- SUID文件列表: [具体的SUID文件]
- SGID文件数量: [数量]
- SGID文件列表: [具体的SGID文件]
- 权限配置问题: [不安全的权限设置]
- 提权路径: [可能的提权攻击路径]
- 风险评估: [权限提升风险的严重程度]

### 2.4 测试项：配置文件安全性
**测试目的**: 检查服务是否配置不当
**测试结果**:
- 检查的配置文件: [文件列表]
- 配置错误数量: [数量]
- 具体问题: [配置错误的详细描述]
- 弱配置: [不安全的配置项]
- 默认配置: [未修改的默认配置]
- 风险评估: [配置问题可能导致的安全漏洞]

---

## 3. 二进制文件安全性

### 3.1 测试项：编译保护机制检测
**测试目的**: 验证二进制加固覆盖率
**测试结果**:
- 分析的二进制文件数量: [数量]
- 启用的保护机制: [NX/ASLR/Stack Canary等]
- 缺失的保护机制: [列表]
- 加固覆盖率: [百分比]
- 高危二进制文件: [缺乏保护的文件列表]
- 风险评估: [二进制保护不足的漏洞利用风险]

### 3.2 测试项：危险函数调用扫描
**测试目的**: 发现缓冲区溢出隐患
**测试结果**:
- 扫描的二进制文件: [文件列表]
- 危险函数调用次数: [数量]
- 发现的危险函数: [strcpy/gets/sprintf等]
- 缓冲区溢出风险点: [具体位置]
- 漏洞利用可能性: [高/中/低]
- 风险评估: [内存安全漏洞的严重程度]

### 3.3 测试项：第三方库 CVE 关联
**测试目的**: 识别过时的开源组件
**测试结果**:
- 第三方库总数: [数量]
- 过时的库数量: [数量]
- 已知CVE漏洞: [CVE编号列表]
- 影响的库: [库名称和版本]
- 严重程度分布: [严重/高危/中危/低危]
- 修复建议: [升级建议]
- 风险评估: [已知漏洞的可利用性分析]

### 3.4 测试项：字符串与硬编码逻辑分析
**测试目的**: 逆向通信协议逻辑
**测试结果**:
- 敏感字符串数量: [数量]
- 硬编码的IP/端口: [列表]
- 加密密钥字符串: [发现的密钥材料]
- 协议命令字符串: [通信协议标识]
- 调试信息泄露: [调试字符串]
- 风险评估: [信息泄露对安全的影响]

---

## 4. 动态仿真与交互测试

### 4.1 测试项：固件环境仿真
**测试目的**: 构建可运行的调试环境
**测试结果**:
- 仿真工具: [QEMU/Firmadyne等]
- 仿真状态: [成功/部分成功/失败]
- 启动的服务: [服务列表]
- 网络配置: [网络设置]
- 限制因素: [仿真的局限性]
- 可进行的测试: [可在仿真环境中执行的测试]

### 4.2 测试项：运行时系统调用监控
**测试目的**: 监控可疑进程行为
**测试结果**:
- 监控工具: [strace/ltrace等]
- 监控的进程: [进程列表]
- 异常系统调用: [可疑的调用序列]
- 网络活动: [网络连接行为]
- 文件操作: [文件访问行为]
- 风险评估: [运行时行为的安全性分析]

### 4.3 测试项：通信协议重放攻击
**测试目的**: 验证认证逻辑
**测试结果**:
- 测试的协议: [协议类型]
- 重放测试结果: [成功/失败]
- 认证绕过可能性: [是/否]
- 会话管理: [会话令牌的处理]
- 时间戳验证: [是否存在时间戳检查]
- 风险评估: [重放攻击的可行性]

### 4.4 测试项：端口模糊测试
**测试目的**: 发现内存破坏漏洞
**测试结果**:
- 测试工具: [BOOFuzz等]
- 测试的端口: [端口号和协议]
- 发送的测试用例数: [数量]
- 发现的异常: [崩溃或异常行为]
- 漏洞确认: [确认的漏洞]
- 风险评估: [发现漏洞的可利用性]

---

## 5. 恶意软件特征与持久化检测

### 5.1 测试项：启动项与持久化分析
**测试目的**: 寻找隐藏的后门启动逻辑
**测试结果**:
- 启动脚本分析: [init.d/rc.local等]
- 启动项数量: [数量]
- 可疑启动项: [列表]
- 后门特征: [发现的后门模式]
- 持久化机制: [恶意代码的持久化方法]
- 风险评估: [持久化后门的威胁程度]

### 5.2 测试项：恶意代码指纹匹配
**测试目的**: 识别已知僵尸网络家族
**测试结果**:
- YARA规则匹配数: [数量]
- 匹配的恶意软件家族: [家族名称]
- 恶意文件位置: [文件路径]
- C2地址: [发现的服务器地址]
- IoC提取: [威胁指标列表]
- 风险评估: [恶意软件的功能和危害]

### 5.3 测试项：反分析与混淆检测
**测试目的**: 识别攻击者对抗手段
**测试结果**:
- 混淆技术: [加壳/代码混淆等]
- 反调试特征: [反调试技术]
- 加密使用: [文件加密/字符串加密]
- 虚拟机检测: [反VM技术]
- 代码完整性: [代码是否被篡改]
- 风险评估: [对抗手段对分析的影响]

---

## 6. 更新机制安全

### 6.1 测试项：固件签名校验测试
**测试目的**: 验证签名强制性
**测试结果**:
- 签名机制: [是否存在签名验证]
- 签名算法: [使用的签名算法]
- 签名验证强度: [强/弱/无]
- 签名绕过可能性: [是/否]
- 公钥存储: [公钥的存储安全性]
- 风险评估: [签名机制缺陷的风险]

### 6.2 测试项：更新传输安全性
**测试目的**: 评估 MITM 风险
**测试结果**:
- 更新协议: [HTTP/HTTPS/其他]
- 加密传输: [是/否]
- 证书验证: [是否存在]
- 中间人攻击可能性: [高/中/低]
- 更新服务器: [服务器配置]
- 风险评估: [更新过程的安全性]

### 6.3 测试项：版本回滚防御测试
**测试目的**: 防止降级攻击
**测试结果**:
- 版本检查机制: [是否存在]
- 版本比较逻辑: [比较方法]
- 回滚防护: [强/弱/无]
- 降级攻击可能性: [是/否]
- 已知漏洞版本: [可被降级的版本]
- 风险评估: [版本回滚攻击的风险]

---

## 综合分析与建议

### 风险统计
- **严重风险**: [数量]个
- **高危风险**: [数量]个
- **中危风险**: [数量]个
- **低危风险**: [数量]个

### 主要安全发现
1. **发现1**: [描述]
   - **风险等级**: [严重/高危/中危/低危]
   - **影响范围**: [受影响的组件]
   - **修复建议**: [具体修复措施]

2. **发现2**: [描述]
   - **风险等级**: [严重/高危/中危/低危]
   - **影响范围**: [受影响的组件]
   - **修复建议**: [具体修复措施]

### 修复优先级
1. **立即修复** (严重风险): [问题列表]
2. **高优先级修复** (高危风险): [问题列表]
3. **中优先级修复** (中危风险): [问题列表]
4. **低优先级修复** (低危风险): [问题列表]

### 合规性评估
- **安全标准符合性**: [对相关安全标准的评估]
- **法律法规符合性**: [对相关法律法规的评估]

### 分析工具和方法
- **使用的工具**: [工具列表]
- **分析方法**: [主要分析方法]
- **文件哈希**: [固件和关键文件的哈希值]

### 威胁指标
- **网络威胁指标**: [IP地址/域名等]
- **文件哈希**: [可疑文件的哈希]
- **已知恶意软件特征**: [匹配的恶意软件特征]

---
```

#### 中文报告模板完整版

```markdown
# IoT固件静态安全分析报告

## 文档信息
- **报告标题**: [设备名称/型号]固件安全分析报告
- **报告编号**: [唯一编号]
- **分析日期**: [YYYY-MM-DD]
- **报告版本**: v1.0
- **报告状态**: [草稿/已完成]
- **保密级别**: [内部/机密/绝密]

## 执行摘要
### 分析概述
本报告针对[设备名称]型号[型号]的固件进行了全面的静态安全分析。分析发现了[X]个严重安全问题、[Y]个高危问题和[Z]个中危问题。

### 主要发现
- 🚨 **严重发现1**: [简要描述]
- 🚨 **严重发现2**: [简要描述]  
- ⚠️ **高危发现1**: [简要描述]

### 风险评估
- **整体风险等级**: 严重/高危/中危/低危
- **可利用性**: 高/中/低
- **影响程度**: 严重/中等/轻微
- **修复优先级**: 立即/高/中/低

## 1. 固件信息分析

### 1.1 基本元数据
| 项目 | 内容 |
|------|------|
| 固件文件名 | [文件名] |
| 文件大小 | [大小] |
| MD5哈希 | [哈希值] |
| SHA256哈希 | [哈希值] |
| 固件版本 | [版本号] |
| 架构类型 | [ARM/MIPS/x86等] |
| 文件系统 | [SquashFS/JFFS2等] |
| 加密状态 | [加密/未加密] |

### 1.2 构建信息
- **构建时间**: [时间戳]
- **编译器版本**: [版本信息]
- **构建环境**: [开发环境信息]
- **厂商信息**: [制造商名称]

### 1.3 固件结构分析
**分区布局**:
- [分区1]: [大小] - [用途]
- [分区2]: [大小] - [用途]
- [分区3]: [大小] - [用途]

**文件系统类型**:
- 主要文件系统: [类型]
- 配置文件系统: [类型]
- 数据文件系统: [类型]

## 2. 深度安全分析

### 2.1 Android系统分析 (如适用)
**系统分区分析**:
- Android版本: [版本号]
- 安全补丁级别: [日期]
- SELinux状态: [启用/禁用/宽松模式] ⚠️
- 调试功能: [启用/禁用] ⚠️

**网络配置泄露**:
- 发现IP地址: [数量]个
- 发现URL: [数量]个  
- 发现域名: [数量]个
- MAC地址: [数量]个

### 2.2 内核安全分析
**内核版本**: [版本信息]
**关键安全配置**:
- KASLR: [启用/禁用]
- Stack Protector: [启用/禁用]
- CFI: [启用/禁用]
- SELinux: [状态] ⚠️

**危险内核符号**:
- [符号1]: [风险描述]
- [符号2]: [风险描述]

### 2.3 凭据和密钥分析
**发现的敏感信息**:
- 硬编码密码: [数量]个
- API密钥: [数量]个
- 数据库连接字符串: [数量]个
- SSH私钥: [数量]个
- 证书文件: [数量]个

**高危凭据详情**:
| 类型 | 位置 | 内容摘要 | 风险等级 |
|------|------|----------|----------|
| [类型] | [路径] | [描述] | [等级] |

### 2.4 启动配置分析
**启动服务统计**:
- 总服务数: [数量]
- 网络服务: [数量]
- 系统服务: [数量]
- 调试服务: [数量] ⚠️

**系统属性安全**:
- `ro.debuggable`: [值] ⚠️
- `ro.secure`: [值]
- `persist.sys.usb.config`: [值]

## 3. 安全发现详情

### 3.1 严重安全发现

#### 🚨 发现1: [安全问题标题]
**CVE编号**: [如适用]
**CVSS评分**: [评分]
**风险等级**: 严重

**技术细节**:
- **漏洞位置**: `[文件路径]:[行号]`
- **漏洞类型**: [分类]
- **影响组件**: [组件名称]
- **利用前提**: [利用条件]

**漏洞描述**:
[详细的漏洞描述，包括技术原理和攻击场景]

**漏洞证据**:
```bash
[代码片段或配置内容]
```

**影响评估**:
- **机密性影响**: [高/中/低]
- **完整性影响**: [高/中/低]
- **可用性影响**: [高/中/低]
- **权限提升**: [是/否]
- **远程利用**: [是/否]

**修复建议**:
1. **短期缓解**: [临时修复方案]
2. **长期修复**: [永久修复方案]
3. **验证方法**: [修复验证步骤]

### 3.2 高危安全发现

#### ⚠️ 发现1: [安全问题标题]
**CVSS评分**: [评分]
**风险等级**: 高危

[按照严重发现的格式详细描述]

### 3.3 中危安全发现

#### 🔶 发现1: [安全问题标题]
**CVSS评分**: [评分]
**风险等级**: 中危

[简化版描述]

## 4. 威胁指标和工件

### 4.1 网络威胁指标
**IP地址**:
- [IP1]: [地理位置] - [威胁等级]
- [IP2]: [地理位置] - [威胁等级]

**域名**:
- [域名1]: [威胁描述]
- [域名2]: [威胁描述]

**URL**:
- [URL1]: [威胁描述]

### 4.2 文件哈希
**可疑文件**:
- 文件: `[文件路径]`
- SHA256: `[哈希值]`
- 威胁等级: [等级]
- 检测率: [VirusTotal检测率]

### 4.3 已知恶意软件特征
- [恶意软件家族]: [检测结果]
- [YARA规则]: [匹配的规则]
- [行为特征]: [恶意行为描述]

## 5. 合规性评估

### 5.1 安全标准符合性
- **OWASP IoT Top 10**: [符合/不符合] - [详细说明]
- **CWE-262**: [符合/不符合]
- **CWE-359**: [符合/不符合]
- **行业基线**: [符合/不符合]

### 5.2 法律法规符合性
- **网络安全法**: [评估结果]
- **数据保护法**: [评估结果]
- **行业标准**: [评估结果]

## 6. 修复建议和优先级

### 6.1 立即修复 (严重风险)
1. **[问题1]**
   - 修复步骤: [详细步骤]
   - 预计时间: [时间估算]
   - 验证方法: [验证步骤]

### 6.2 高优先级修复 (高危风险)
1. **[问题1]**
   - 修复步骤: [详细步骤]
   - 预计时间: [时间估算]

### 6.3 中优先级修复 (中危风险)
1. **[问题1]**
   - 修复步骤: [详细步骤]

## 7. 附录

### 7.1 分析工具和方法
- **静态分析工具**: [工具列表和版本]
- **分析方法**: [分析流程说明]
- **数据库参考**: [漏洞数据库]

### 7.2 完整文件清单
[所有分析文件的结构化列表]

### 7.3 分析脚本
[用于自动化分析的脚本代码]

### 7.4 参考文档
- [相关文档链接]
- [漏洞公告链接]
- [最佳实践指南]
```

#### 分析过程记录要求

**每个分析阶段都必须记录**:

1. **时间戳记录**: 每个操作的精确时间
2. **命令执行记录**: 完整的命令和参数
3. **输出结果记录**: 原始输出和分析结果
4. **分析结论**: 基于结果的专业判断
5. **下一步行动**: 后续分析计划

**分析过程文档结构**:
```
分析过程文档/
├── 01-固件基本信息收集.md
├── 02-熵分析.md  
├── 03-固件提取.md
├── 04-文件系统分析.md
├── 05-二进制安全分析.md
├── 06-凭据搜索.md
├── 07-内核安全分析.md
├── 08-启动配置分析.md
├── 09-网络配置分析.md
└── 10-综合威胁评估.md
```

#### 报告质量标准

**中文报告必须满足**:

1. **完整性**: 涵盖所有分析阶段和发现
2. **准确性**: 技术细节准确无误
3. **可读性**: 中文表达清晰，专业术语准确
4. **可操作性**: 提供具体的修复建议和验证方法
5. **可追溯性**: 所有发现都有证据支撑
6. **专业性**: 符合行业标准和最佳实践

#### 双语输出要求

**主报告**: 中文（主要输出格式）
**辅助报告**: 英文（用于国际兼容性）

所有关键发现、技术细节、修复建议都必须在中文报告中详细说明，英文报告作为补充。

## Handling Different Firmware Formats

IoT firmware comes in various formats. Here's how to handle common ones:

**Standard Formats** (binwalk handles well):
- `.bin`, `.img` - Direct analysis with binwalk
- `.trx` - May need trx tools after binwalk extraction
- `.tar`, `.gz`, `.bz2`, `.xz`, `.lzma`, `.7z`, `.rar`, `.zip` - Extract first, then analyze contents
- `.elf` - ELF executable; analyze with readelf, objdump, Ghidra

**Filesystem Images** (dedicated extraction tools):
- `.squashfs`, `.sqsh` - Use `unsquashfs -d dest squashfs.img` or `squashfs-tools`
- `.jffs2` - Use `jffs2reader --extract` or extract with binwalk
- `.ubi`, `.ubifs` - Use `ubireader_extract_files` or `ubi-utils`
- `.yaffs2` - Use `yaffs2utils` or extract with binwalk
- `.cramfs` - Use `cramfsck -x dest cramfs.img` or extract with binwalk
- `.cpio`, `.cpio.gz` - Use `cpio -idmv < file.img` or `zcat | cpio -idmv`

**Kernel Images**:
- `.vmlinuz`, `.zImage`, `uImage` - Extract with binwalk or use `extract-ximage`
- May contain compressed kernel (gzip, LZMA, XZ)
- After extraction: analyze with `file` and binwalk

**Vendor-Specific Formats** (may require specialized tools):
- `.enc`, `.encrypted` - Check entropy analysis for encryption patterns
- `.cap` - Container format; try `binwalk -u` first
- `.pkg`, `.apk` - Package format; may need vendor unpacking tools
- `.rom`, `.efi` - Use UEFITool for UEFI firmware analysis
- `.sys`, `.chk`, `.dlf` - Router/vendor-specific formats; try binwalk first
- `.rbi` - Reliance Boot Image; use specialized RBI tools
- `.fw`, `.fw2` - Generic firmware; try binwalk or vendor tools
- `.dtb` - Device Tree Blob; use `dtc` (device tree compiler) to decompile

**No Extension** (common with vendor downloads):
- Run `file` command to identify format
- Check file header (magic bytes) with `hexdump -C firmware | head`
- Try binwalk regardless of extension

**.nuzip Format** (vendor-specific container):
```bash
# Extract .nuzip container
unzip -l firmware.nuzip                    # List contents
unzip -o firmware.nuzip -d extracted/       # Extract to directory
cd extracted/

# Typically contains:
# firmware.zip - The actual firmware archive
# metadata.json - Version info, signatures, etc.

# Analyze the ZIP file
unzip -l firmware.zip                      # List firmware contents
mkdir firmware_contents
unzip -o firmware.zip -d firmware_contents/

# Check metadata JSON
cat metadata.json | jq '.'                 # Pretty-print JSON
```

**Multi-Stage Firmware** (common in router firmware):
1. Extract outer container: `binwalk -u firmware.file`
2. Analyze extracted inner firmware image
3. Repeat until filesystem is exposed

**Encrypted Firmware Detection**:
```bash
# High entropy (>0.9) indicates encryption
binwalk -E encrypted_firmware.bin

# Common encryption indicators:
# - Entropy consistently near 1.0
# - No recognizable headers/magic bytes
# - Vendor-specific encryption patterns
```

## Common Pitfalls

- **Missing encrypted firmware**: Always run entropy analysis first
- **Incomplete extraction**: Use recursive extraction (-Me flag)
- **Overlooking modified libraries**: Check .so files for backdoors
- **Ignoring startup scripts**: Critical for persistence analysis
- **Forgetting web interfaces**: Often contain the most serious vulnerabilities
- **Not checking version information**: Essential for CVE lookup
- **Analysis paralysis**: Focus on high-risk findings first

## Automation Scripts

The `scripts/` directory contains utilities for:

- `extract_firmware.sh`: Automated firmware extraction
- `credential_harvester.py`: Search for credentials and keys
- `binary_checker.sh`: Batch checksec analysis
- `version_scanner.py`: Extract version information for CVE lookup
- `ioc_extractor.py`: Extract IoCs from firmware
- `docker_analysis_setup.sh`: Docker environment setup script
- `install_tools.sh`: Automated tool installation script

**Additional utility scripts**:

```bash
#!/bin/bash
# docker_analysis_setup.sh - Quick Docker environment setup
# Usage: ./docker_analysis_setup.sh

set -e

echo "[*] Creating firmware analysis Docker environment..."

# Create persistent container
docker run -d --name firmware-analysis \
    -v ~/firmware-work:/workspace \
    -v ~/firmware-tools:/tools \
    kalilinux/kali-rolling tail -f /dev/null

echo "[*] Installing tools in container..."
docker exec firmware-analysis bash -c "
    apt update && apt upgrade -y
    apt install -y binwalk squashfs-tools ubireader jffs2reader \
        yara checksec python3 python3-pip git vim wget \
        file hexdump xz-utils lzma cpio \
        libcrypt-cipher-xs-perl liblwp-protocol-https-perl
    pip3 install binwalk yara-python capstone pyelftools
"

echo "[+] Docker environment ready!"
echo "[*] Enter with: docker exec -it firmware-analysis bash"
```

```bash
#!/bin/bash
# quick_scan.sh - Fast firmware security scan
# Usage: ./quick_scan.sh <firmware_file>

FIRMWARE="$1"

if [ -z "$FIRMWARE" ]; then
    echo "Usage: $0 <firmware_file>"
    exit 1
fi

echo "[*] Quick security scan for: $FIRMWARE"
echo ""

# Basic info
echo "=== Firmware Information ==="
file "$FIRMWARE"
ls -lh "$FIRMWARE"
md5sum "$FIRMWARE"
sha256sum "$FIRMWARE"
echo ""

# Entropy check
echo "=== Entropy Analysis ==="
binwalk -E "$FIRMWARE" | head -20
echo ""

# Quick scan
echo "=== Quick Scan ==="
binwalk "$FIRMWARE"
echo ""

# Extract if not encrypted
if ! binwalk -E "$FIRMWARE" | grep -q "Entropy: 1.0"; then
    echo "[*] Extracting firmware..."
    binwalk -Me "$FIRMWARE" --run-as=root
    echo "[+] Extraction complete"
else
    echo "[!] Firmware appears encrypted, skipping extraction"
fi
```

```bash
#!/bin/bash
# binary_security_audit.sh - Batch binary security checks
# Usage: ./binary_security_audit.sh <extracted_rootfs>

ROOTFS="$1"

if [ -z "$ROOTFS" ]; then
    echo "Usage: $0 <rootfs_directory>"
    exit 1
fi

echo "[*] Performing binary security audit..."

# Find all ELF binaries
echo "=== Finding ELF binaries ==="
find "$ROOTFS" -type f -exec file {} \; | grep ELF | cut -d: -f1 > /tmp/binaries.txt
echo "Found $(wc -l < /tmp/binaries.txt) binaries"
echo ""

# Check SUID binaries
echo "=== SUID Binaries ==="
find "$ROOTFS" -perm -4000 -type f -exec ls -la {} \;
echo ""

# Check SGID binaries
echo "=== SGID Binaries ==="
find "$ROOTFS" -perm -2000 -type f -exec ls -la {} \;
echo ""

# Run checksec on key binaries
echo "=== Binary Security Checks ==="
for binary in $(cat /tmp/binaries.txt | head -20); do
    if [ -f "$binary" ]; then
        echo "Checking: $binary"
        checksec --file="$binary" 2>/dev/null || echo "  checksec failed"
    fi
done

echo ""
echo "[+] Audit complete"
```

Use these scripts to speed up repetitive analysis tasks and ensure consistency across multiple firmware images.

## HTML Report Generation

In addition to Markdown reports, you can generate professional HTML reports for better presentation and sharing.

### HTML Report Generator Script

```python
#!/usr/bin/env python3
# html_report_generator.py - Generate HTML security analysis reports
# Usage: python3 html_report_generator.py --input report.md --output report.html

import argparse
import json
import os
from datetime import datetime
from pathlib import Path

class HTMLReportGenerator:
    """Generate professional HTML security analysis reports"""

    def __init__(self, template_dir=None):
        self.template_dir = template_dir or os.path.dirname(__file__)

    def generate_html_report(self, data, output_path):
        """Generate complete HTML report from analysis data"""
        html_content = self._build_html_template(data)
        
        with open(output_path, 'w', encoding='utf-8') as f:
            f.write(html_content)
        
        print(f"[+] HTML report generated: {output_path}")
        return output_path

    def _build_html_template(self, data):
        """Build complete HTML template with embedded CSS"""
        return f"""<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{data.get('title', 'IoT固件静态安全分析报告')}</title>
    <style>
        {self._get_css_styles()}
    </style>
    <script>
        {self._get_javascript()}
    </script>
</head>
<body>
    <div class="container">
        {self._generate_header(data)}
        {self._generate_executive_summary(data)}
        {self._generate_findings_sections(data)}
        {self._generate_footer(data)}
    </div>
</body>
</html>"""

    def _get_css_styles(self):
        """Return embedded CSS styles"""
        return """
        * {{
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }}
        
        body {{
            font-family: 'Segoe UI', 'Microsoft YaHei', Arial, sans-serif;
            line-height: 1.6;
            color: #333;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 20px;
        }}
        
        .container {{
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            border-radius: 10px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            overflow: hidden;
        }}
        
        .header {{
            background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%);
            color: white;
            padding: 40px;
            text-align: center;
        }}
        
        .header h1 {{
            font-size: 2.5em;
            margin-bottom: 10px;
            font-weight: 700;
        }}
        
        .header .subtitle {{
            font-size: 1.2em;
            opacity: 0.9;
        }}
        
        .meta-info {{
            display: flex;
            justify-content: center;
            gap: 30px;
            margin-top: 20px;
            flex-wrap: wrap;
        }}
        
        .meta-item {{
            background: rgba(255,255,255,0.1);
            padding: 10px 20px;
            border-radius: 5px;
        }}
        
        .meta-label {{
            font-weight: 600;
            margin-right: 10px;
        }}
        
        .content {{
            padding: 40px;
        }}
        
        .section {{
            margin-bottom: 50px;
        }}
        
        .section-title {{
            font-size: 1.8em;
            color: #1e3c72;
            border-bottom: 3px solid #667eea;
            padding-bottom: 10px;
            margin-bottom: 25px;
        }}
        
        .subsection {{
            margin-bottom: 30px;
            padding-left: 20px;
            border-left: 4px solid #667eea;
        }}
        
        .subsection-title {{
            font-size: 1.4em;
            color: #2a5298;
            margin-bottom: 15px;
        }}
        
        .risk-badge {{
            display: inline-block;
            padding: 5px 15px;
            border-radius: 20px;
            font-weight: 600;
            font-size: 0.9em;
            margin-left: 10px;
        }}
        
        .risk-critical {{
            background: #dc3545;
            color: white;
        }}
        
        .risk-high {{
            background: #fd7e14;
            color: white;
        }}
        
        .risk-medium {{
            background: #ffc107;
            color: #333;
        }}
        
        .risk-low {{
            background: #28a745;
            color: white;
        }}
        
        .finding {{
            background: #f8f9fa;
            border-left: 5px solid #667eea;
            padding: 20px;
            margin-bottom: 20px;
            border-radius: 5px;
        }}
        
        .finding.critical {{
            border-left-color: #dc3545;
            background: #fff5f5;
        }}
        
        .finding.high {{
            border-left-color: #fd7e14;
            background: #fff8f0;
        }}
        
        .finding.medium {{
            border-left-color: #ffc107;
            background: #fffbf0;
        }}
        
        .finding.low {{
            border-left-color: #28a745;
            background: #f0fff4;
        }}
        
        .finding-title {{
            font-size: 1.3em;
            font-weight: 600;
            margin-bottom: 10px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }}
        
        .finding-content {{
            margin-top: 15px;
        }}
        
        .code-block {{
            background: #2d2d2d;
            color: #f8f8f2;
            padding: 15px;
            border-radius: 5px;
            overflow-x: auto;
            margin: 15px 0;
            font-family: 'Courier New', monospace;
            font-size: 0.9em;
        }}
        
        table {{
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }}
        
        th {{
            background: #1e3c72;
            color: white;
            padding: 15px;
            text-align: left;
            font-weight: 600;
        }}
        
        td {{
            padding: 12px 15px;
            border-bottom: 1px solid #ddd;
        }}
        
        tr:hover {{
            background: #f5f5f5;
        }}
        
        .summary-cards {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin: 30px 0;
        }}
        
        .summary-card {{
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 25px;
            border-radius: 10px;
            text-align: center;
            box-shadow: 0 5px 15px rgba(0,0,0,0.2);
        }}
        
        .summary-card.critical {{
            background: linear-gradient(135deg, #dc3545 0%, #c82333 100%);
        }}
        
        .summary-card.high {{
            background: linear-gradient(135deg, #fd7e14 0%, #e65100 100%);
        }}
        
        .summary-card.medium {{
            background: linear-gradient(135deg, #ffc107 0%, #ff9800 100%);
        }}
        
        .summary-card.low {{
            background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
        }}
        
        .summary-card h3 {{
            font-size: 3em;
            margin-bottom: 10px;
        }}
        
        .summary-card p {{
            font-size: 1.1em;
            opacity: 0.9;
        }}
        
        .remediation {{
            background: #e7f3ff;
            border-left: 5px solid #2196F3;
            padding: 20px;
            margin-top: 15px;
            border-radius: 5px;
        }}
        
        .remediation-title {{
            color: #1976D2;
            font-weight: 600;
            margin-bottom: 10px;
        }}
        
        .footer {{
            background: #1e3c72;
            color: white;
            padding: 30px;
            text-align: center;
        }}
        
        .toc {{
            background: #f8f9fa;
            padding: 25px;
            border-radius: 10px;
            margin-bottom: 30px;
        }}
        
        .toc-title {{
            font-size: 1.5em;
            margin-bottom: 15px;
            color: #1e3c72;
        }}
        
        .toc ul {{
            list-style: none;
        }}
        
        .toc li {{
            padding: 8px 0;
            border-bottom: 1px solid #ddd;
        }}
        
        .toc a {{
            color: #667eea;
            text-decoration: none;
            transition: color 0.3s;
        }}
        
        .toc a:hover {{
            color: #2a5298;
        }}
        
        @media print {{
            body {{
                background: white;
                padding: 0;
            }}
            .container {{
                box-shadow: none;
            }}
            .section {{
                page-break-inside: avoid;
            }}
        }}
        
        @media (max-width: 768px) {{
            .header h1 {{
                font-size: 1.8em;
            }}
            .meta-info {{
                flex-direction: column;
                gap: 10px;
            }}
            .summary-cards {{
                grid-template-columns: 1fr;
            }}
        }}
        """

    def _get_javascript(self):
        """Return embedded JavaScript"""
        return """
        // Smooth scroll for TOC links
        document.addEventListener('DOMContentLoaded', function() {
            const links = document.querySelectorAll('.toc a');
            links.forEach(link => {
                link.addEventListener('click', function(e) {
                    e.preventDefault();
                    const targetId = this.getAttribute('href').substring(1);
                    const targetElement = document.getElementById(targetId);
                    if (targetElement) {
                        targetElement.scrollIntoView({ behavior: 'smooth', block: 'start' });
                    }
                });
            });
            
            // Add animation to summary cards
            const cards = document.querySelectorAll('.summary-card');
            cards.forEach((card, index) => {
                card.style.animationDelay = `${index * 0.1}s`;
            });
        });
        """

    def _generate_header(self, data):
        """Generate report header section"""
        return f"""
        <div class="header">
            <h1>{data.get('title', 'IoT固件静态安全分析报告')}</h1>
            <p class="subtitle">{data.get('subtitle', '专业安全分析报告')}</p>
            <div class="meta-info">
                <div class="meta-item">
                    <span class="meta-label">报告编号:</span>
                    <span>{data.get('report_id', 'N/A')}</span>
                </div>
                <div class="meta-item">
                    <span class="meta-label">分析日期:</span>
                    <span>{data.get('analysis_date', datetime.now().strftime('%Y-%m-%d'))}</span>
                </div>
                <div class="meta-item">
                    <span class="meta-label">分析师:</span>
                    <span>{data.get('analyst', 'Security Team')}</span>
                </div>
                <div class="meta-item">
                    <span class="meta-label">风险等级:</span>
                    <span class="risk-badge risk-{data.get('overall_risk', 'medium').lower()}">
                        {data.get('overall_risk_label', '中危')}
                    </span>
                </div>
            </div>
        </div>
        """

    def _generate_executive_summary(self, data):
        """Generate executive summary section"""
        summary = data.get('executive_summary', {})
        findings = data.get('findings', {})
        
        return f"""
        <div class="content">
            <div class="section" id="executive-summary">
                <h2 class="section-title">执行摘要</h2>
                
                <div class="summary-cards">
                    <div class="summary-card critical">
                        <h3>{findings.get('critical_count', 0)}</h3>
                        <p>严重风险</p>
                    </div>
                    <div class="summary-card high">
                        <h3>{findings.get('high_count', 0)}</h3>
                        <p>高危风险</p>
                    </div>
                    <div class="summary-card medium">
                        <h3>{findings.get('medium_count', 0)}</h3>
                        <p>中危风险</p>
                    </div>
                    <div class="summary-card low">
                        <h3>{findings.get('low_count', 0)}</h3>
                        <p>低危风险</p>
                    </div>
                </div>
                
                <div class="subsection">
                    <h3 class="subsection-title">分析概述</h3>
                    <p>{summary.get('overview', '本报告对IoT设备固件进行了全面的静态安全分析。')}</p>
                </div>
                
                <div class="subsection">
                    <h3 class="subsection-title">主要发现</h3>
                    <ul>
                        {self._format_list(summary.get('key_findings', []))}
                    </ul>
                </div>
            </div>
        </div>
        """

    def _generate_findings_sections(self, data):
        """Generate findings sections"""
        findings = data.get('detailed_findings', [])
        sections_html = '<div class="content">'
        
        for section in findings:
            sections_html += f"""
            <div class="section" id="{section.get('id', 'section')}">
                <h2 class="section-title">{section.get('title', 'Section')}</h2>
                {self._generate_section_content(section)}
            </div>
            """
        
        sections_html += '</div>'
        return sections_html

    def _generate_section_content(self, section):
        """Generate content for a section"""
        content = section.get('content', [])
        html = ''
        
        for item in content:
            if item.get('type') == 'finding':
                html += self._generate_finding(item)
            elif item.get('type') == 'table':
                html += self._generate_table(item)
            elif item.get('type') == 'text':
                html += f'<p>{item.get("text", "")}</p>'
        
        return html

    def _generate_finding(self, finding):
        """Generate a single finding block"""
        risk_level = finding.get('risk_level', 'low').lower()
        
        return f"""
        <div class="finding {risk_level}">
            <div class="finding-title">
                <span>{finding.get('title', 'Finding')}</span>
                <span class="risk-badge risk-{risk_level}">
                    {finding.get('risk_label', 'Low')}
                </span>
            </div>
            <div class="finding-content">
                <p><strong>CVE编号:</strong> {finding.get('cve', 'N/A')}</p>
                <p><strong>CVSS评分:</strong> {finding.get('cvss_score', 'N/A')}</p>
                <p><strong>漏洞位置:</strong> <code>{finding.get('location', 'N/A')}</code></p>
                
                <p><strong>漏洞描述:</strong></p>
                <p>{finding.get('description', '')}</p>
                
                {self._generate_code_block(finding.get('evidence'))}
                
                <p><strong>影响评估:</strong></p>
                <ul>
                    <li>机密性影响: {finding.get('confidentiality_impact', 'N/A')}</li>
                    <li>完整性影响: {finding.get('integrity_impact', 'N/A')}</li>
                    <li>可用性影响: {finding.get('availability_impact', 'N/A')}</li>
                </ul>
                
                {self._generate_remediation(finding.get('remediation'))}
            </div>
        </div>
        """

    def _generate_code_block(self, code):
        """Generate code block if code exists"""
        if code:
            return f'<div class="code-block">{self._escape_html(code)}</div>'
        return ''

    def _generate_remediation(self, remediation):
        """Generate remediation section"""
        if remediation:
            return f"""
            <div class="remediation">
                <div class="remediation-title">修复建议</div>
                <p><strong>短期缓解:</strong> {remediation.get('short_term', 'N/A')}</p>
                <p><strong>长期修复:</strong> {remediation.get('long_term', 'N/A')}</p>
                <p><strong>验证方法:</strong> {remediation.get('verification', 'N/A')}</p>
            </div>
            """
        return ''

    def _generate_table(self, table_data):
        """Generate HTML table"""
        headers = table_data.get('headers', [])
        rows = table_data.get('rows', [])
        
        html = '<table>'
        html += '<thead><tr>'
        for header in headers:
            html += f'<th>{header}</th>'
        html += '</tr></thead><tbody>'
        
        for row in rows:
            html += '<tr>'
            for cell in row:
                html += f'<td>{cell}</td>'
            html += '</tr>'
        
        html += '</tbody></table>'
        return html

    def _generate_footer(self, data):
        """Generate report footer"""
        return f"""
        <div class="footer">
            <p>报告生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
            <p>保密级别: {data.get('classification', '内部')}</p>
            <p>© {datetime.now().year} Security Analysis Team. All rights reserved.</p>
        </div>
        """

    def _format_list(self, items):
        """Format list items as HTML"""
        return ''.join([f'<li>{item}</li>' for item in items])

    def _escape_html(self, text):
        """Escape HTML special characters"""
        if not text:
            return ''
        return (str(text)
                .replace('&', '&amp;')
                .replace('<', '&lt;')
                .replace('>', '&gt;')
                .replace('"', '&quot;')
                .replace("'", '&#039;'))


def markdown_to_html(markdown_file, html_file):
    """Convert Markdown report to HTML using basic parsing"""
    import re
    
    with open(markdown_file, 'r', encoding='utf-8') as f:
        md_content = f.read()
    
    # Basic markdown to HTML conversion
    html_content = md_content
    
    # Headers
    html_content = re.sub(r'^# (.+)$', r'<h1>\1</h1>', html_content, flags=re.MULTILINE)
    html_content = re.sub(r'^## (.+)$', r'<h2>\1</h2>', html_content, flags=re.MULTILINE)
    html_content = re.sub(r'^### (.+)$', r'<h3>\1</h3>', html_content, flags=re.MULTILINE)
    
    # Bold and italic
    html_content = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', html_content)
    html_content = re.sub(r'\*(.+?)\*', r'<em>\1</em>', html_content)
    
    # Code blocks
    html_content = re.sub(r'```(.+?)```', r'<pre><code>\1</code></pre>', html_content, flags=re.DOTALL)
    html_content = re.sub(r'`(.+?)`', r'<code>\1</code>', html_content)
    
    # Links
    html_content = re.sub(r'\[([^\]]+)\]\(([^\)]+)\)', r'<a href="\2">\1</a>', html_content)
    
    # Line breaks and paragraphs
    html_content = html_content.replace('\n\n', '</p><p>')
    html_content = f'<html><head><meta charset="UTF-8"><title>Security Report</title></head><body><p>{html_content}</p></body></html>'
    
    with open(html_file, 'w', encoding='utf-8') as f:
        f.write(html_content)
    
    print(f"[+] HTML report generated: {html_file}")


def main():
    parser = argparse.ArgumentParser(description='Generate HTML security analysis reports')
    parser.add_argument('--input', '-i', required=True, help='Input JSON data file or Markdown report')
    parser.add_argument('--output', '-o', required=True, help='Output HTML file')
    parser.add_argument('--format', '-f', choices=['json', 'markdown'], default='json',
                        help='Input format (json or markdown)')
    
    args = parser.parse_args()
    
    if args.format == 'markdown':
        # Convert Markdown to HTML
        markdown_to_html(args.input, args.output)
    else:
        # Generate HTML from JSON data
        with open(args.input, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        generator = HTMLReportGenerator()
        generator.generate_html_report(data, args.output)


if __name__ == '__main__':
    main()
```

### Markdown to HTML Converter Script

```bash
#!/bin/bash
# convert_md_to_html.sh - Convert Markdown reports to HTML
# Usage: ./convert_md_to_html.sh report.md

MD_FILE="$1"
HTML_FILE="${MD_FILE%.md}.html"

if [ -z "$MD_FILE" ]; then
    echo "Usage: $0 <markdown_file>"
    exit 1
fi

echo "[*] Converting $MD_FILE to HTML..."

# Check if pandoc is available
if command -v pandoc &> /dev/null; then
    pandoc "$MD_FILE" -o "$HTML_FILE" \
        --standalone \
        --metadata title="IoT固件安全分析报告" \
        --css=/usr/share/pandoc/data/default.css \
        --toc \
        --toc-depth=3
    echo "[+] HTML report generated with pandoc: $HTML_FILE"
elif command -v python3 &> /dev/null; then
    python3 html_report_generator.py --input "$MD_FILE" --output "$HTML_FILE" --format markdown
else
    echo "[!] Error: Neither pandoc nor python3 found"
    echo "[!] Install pandoc: sudo apt install pandoc"
    exit 1
fi
```

### Complete Analysis Report Generator

```python
#!/usr/bin/env python3
# generate_complete_report.py - Generate both MD and HTML reports
# Usage: python3 generate_complete_report.py --data analysis_data.json

import argparse
import json
import os
from datetime import datetime
from html_report_generator import HTMLReportGenerator

class FirmwareAnalysisReporter:
    """Generate complete firmware analysis reports in multiple formats"""
    
    def __init__(self, output_dir="reports"):
        self.output_dir = output_dir
        self.html_generator = HTMLReportGenerator()
        os.makedirs(output_dir, exist_ok=True)
    
    def generate_all_reports(self, analysis_data):
        """Generate Markdown and HTML reports"""
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        base_name = f"firmware_analysis_report_{timestamp}"
        
        # Generate Markdown report
        md_file = os.path.join(self.output_dir, f"{base_name}.md")
        self._generate_markdown_report(analysis_data, md_file)
        print(f"[+] Markdown report: {md_file}")
        
        # Generate HTML report
        html_file = os.path.join(self.output_dir, f"{base_name}.html")
        self.html_generator.generate_html_report(analysis_data, html_file)
        print(f"[+] HTML report: {html_file}")
        
        return md_file, html_file
    
    def _generate_markdown_report(self, data, output_file):
        """Generate Markdown format report"""
        md_content = f"""# {data.get('title', 'IoT固件静态安全分析报告')}

## 文档信息
- **报告标题**: {data.get('title', 'N/A')}
- **报告编号**: {data.get('report_id', 'N/A')}
- **分析日期**: {data.get('analysis_date', datetime.now().strftime('%Y-%m-%d'))}
- **分析师**: {data.get('analyst', 'Security Team')}
- **保密级别**: {data.get('classification', '内部')}

## 执行摘要

### 分析概述
{data.get('executive_summary', {}).get('overview', '本报告对IoT设备固件进行了全面的静态安全分析。')}

### 主要发现
"""
        for finding in data.get('executive_summary', {}).get('key_findings', []):
            md_content += f"- {finding}\n"
        
        md_content += f"""
### 风险评估
- **整体风险等级**: {data.get('overall_risk_label', '中危')}
- **严重风险**: {data.get('findings', {}).get('critical_count', 0)}个
- **高危风险**: {data.get('findings', {}).get('high_count', 0)}个
- **中危风险**: {data.get('findings', {}).get('medium_count', 0)}个
- **低危风险**: {data.get('findings', {}).get('low_count', 0)}个

## 详细分析

{self._generate_detailed_findings_md(data.get('detailed_findings', []))}

## 修复建议

{self._generate_remediation_md(data.get('remediation', {}))}

## 附录

### 分析工具
{self._generate_tools_md(data.get('tools', []))}

---
报告生成时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}
"""
        
        with open(output_file, 'w', encoding='utf-8') as f:
            f.write(md_content)
    
    def _generate_detailed_findings_md(self, findings):
        """Generate detailed findings section in Markdown"""
        md = ""
        for section in findings:
            md += f"### {section.get('title', 'Section')}\n\n"
            
            for item in section.get('content', []):
                if item.get('type') == 'finding':
                    risk_icon = {'critical': '🚨', 'high': '⚠️', 'medium': '🔶', 'low': 'ℹ️'}
                    icon = risk_icon.get(item.get('risk_level', 'low').lower(), 'ℹ️')
                    
                    md += f"""#### {icon} {item.get('title', 'Finding')}
- **风险等级**: {item.get('risk_label', 'Low')}
- **CVE编号**: {item.get('cve', 'N/A')}
- **CVSS评分**: {item.get('cvss_score', 'N/A')}
- **漏洞位置**: `{item.get('location', 'N/A')}`

**漏洞描述**:
{item.get('description', '')}

"""
                    if item.get('evidence'):
                        md += f"**漏洞证据**:\n```\n{item.get('evidence')}\n```\n\n"
                    
                    md += self._generate_remediation_md(item.get('remediation', {}))
        
        return md
    
    def _generate_remediation_md(self, remediation):
        """Generate remediation section in Markdown"""
        if not remediation:
            return ""
        
        md = "**修复建议**:\n"
        if remediation.get('short_term'):
            md += f"- 短期缓解: {remediation['short_term']}\n"
        if remediation.get('long_term'):
            md += f"- 长期修复: {remediation['long_term']}\n"
        if remediation.get('verification'):
            md += f"- 验证方法: {remediation['verification']}\n"
        
        return md + "\n"
    
    def _generate_tools_md(self, tools):
        """Generate tools list in Markdown"""
        if not tools:
            return "N/A"
        
        md = ""
        for tool in tools:
            md += f"- **{tool.get('name', 'N/A')}**: {tool.get('version', 'N/A')}\n"
        
        return md


def main():
    parser = argparse.ArgumentParser(description='Generate complete firmware analysis reports')
    parser.add_argument('--data', '-d', required=True, help='Analysis data JSON file')
    parser.add_argument('--output-dir', '-o', default='reports', help='Output directory')
    
    args = parser.parse_args()
    
    with open(args.data, 'r', encoding='utf-8') as f:
        analysis_data = json.load(f)
    
    reporter = FirmwareAnalysisReporter(args.output_dir)
    md_file, html_file = reporter.generate_all_reports(analysis_data)
    
    print(f"\n[✓] Report generation complete!")
    print(f"    Markdown: {md_file}")
    print(f"    HTML:     {html_file}")


if __name__ == '__main__':
    main()
```

### Usage Examples

**Generate HTML report from JSON data:**
```bash
python3 html_report_generator.py --input analysis_data.json --output report.html
```

**Convert Markdown report to HTML:**
```bash
./convert_md_to_html.sh firmware_analysis_report.md
```

**Generate both Markdown and HTML reports:**
```bash
python3 generate_complete_report.py --data analysis_data.json --output-dir ./reports
```

**Install required dependencies:**
```bash
# For better HTML generation with pandoc
sudo apt install pandoc

# For Python-based generation
pip3 install jinja2 markdown
```

### HTML Report Features

- **Professional styling**: Embedded CSS for consistent, professional appearance
- **Responsive design**: Works on desktop, tablet, and mobile devices
- **Print-friendly**: Optimized CSS for printing
- **Interactive elements**: JavaScript for smooth navigation
- **Color-coded risk levels**: Visual indicators for severity
- **Summary cards**: Attractive overview statistics
- **Code syntax highlighting**: Formatted code blocks
- **Tables**: Well-formatted data tables
- **Chinese language support**: UTF-8 encoding for Chinese content
