# IoT Firmware Static Analysis Scripts

This directory contains automation scripts for IoT firmware security analysis.

## Available Scripts

### 1. extract_firmware.sh
**Purpose**: Automated firmware extraction with format detection

**Usage**:
```bash
./extract_firmware.sh <firmware_file>
```

**Features**:
- Supports 25+ firmware formats (.bin, .img, .trx, .nuzip, .squashfs, .jffs2, etc.)
- Automatic entropy analysis for encryption detection
- Recursive extraction with binwalk
- Generates comprehensive analysis reports
- Special handling for vendor-specific formats (.nuzip containers)

**Output**:
- Creates timestamped analysis directory
- Contains firmware info, entropy analysis, extraction logs
- Symbolic links to extracted root filesystem

### 2. credential_harvester.py
**Purpose**: Search for hardcoded credentials and sensitive data

**Usage**:
```bash
python3 credential_harvester.py <extracted_rootfs_directory>
```

**Features**:
- Searches for passwords, API keys, SSH keys, certificates
- Database credentials detection
- JWT tokens and AWS keys identification
- Generates JSON and text reports
- Regex-based pattern matching

**Output**:
- `credential_reports/credentials_<timestamp>.json` - Machine-readable report
- `credential_reports/credentials_<timestamp>.txt` - Human-readable report

### 3. docker_analysis_setup.sh
**Purpose**: Quick Docker environment setup with Kali Linux

**Usage**:
```bash
./docker_analysis_setup.sh
```

**Features**:
- Creates persistent Docker container with all tools
- Automatic tool installation
- Volume mounting for workspace
- Isolated analysis environment

**Output**:
- `firmware-analysis` Docker container
- `~/firmware-work/` workspace directory
- `~/firmware-tools/` tools directory

### 4. quick_scan.sh
**Purpose**: Fast firmware security assessment

**Usage**:
```bash
./quick_scan.sh <firmware_file>
```

**Features**:
- Quick firmware information gathering
- Entropy analysis for encryption detection
- Signature scanning
- Automatic extraction attempt
- Format-specific recommendations

**Output**:
- Terminal output with security findings
- Extraction directory (if successful)
- Next steps recommendations

### 5. binary_security_audit.sh
**Purpose**: Comprehensive binary security analysis

**Usage**:
```bash
./binary_security_audit.sh <extracted_rootfs_directory>
```

**Features**:
- ELF binary discovery
- SUID/SGID privilege escalation analysis
- Security hardening checks (checksec)
- Dangerous function detection
- Hardcoded credential scanning
- Network indicator extraction

**Output**:
- `binary_audit_<timestamp>/` directory with:
  - `binaries.txt` - List of all ELF binaries
  - `suid_binaries.txt` - SUID binaries with permissions
  - `sgid_binaries.txt` - SGID binaries with permissions
  - `checksec_results.txt` - Security hardening analysis
  - `dangerous_functions.txt` - Dangerous function usage
  - `binary_credentials.txt` - Hardcoded credentials
  - `network_indicators.txt` - IPs, URLs, domains

### 6. cve_scanner.sh
**Purpose**: Automated CVE vulnerability scanning for firmware components

**Usage**:
```bash
./cve_scanner.sh --scan <extracted_rootfs_directory>
./cve_scanner.sh --all-formats <extracted_rootfs_directory>
```

**Features**:
- Uses cve-bin-tool for automated CVE detection
- Supports multiple output formats (JSON, CSV, HTML, console)
- Updates CVE database automatically
- Generates comprehensive vulnerability reports
- Chinese report generation support
- Skill integration data export

**Output**:
- `cve_reports/cve_scan_<timestamp>.*` - Scan results in multiple formats
- Detailed vulnerability listings with CVSS scores
- Component version identification
- Critical vulnerability highlighting

**Examples**:
```bash
# Install cve-bin-tool
./cve_scanner.sh --install

# Update CVE database
./cve_scanner.sh --update

# Basic scan with JSON output
./cve_scanner.sh --scan extracted_rootfs/

# Generate all report formats
./cve_scanner.sh --all-formats extracted_rootfs/

# Generate Chinese report
./cve_scanner.sh --scan --report extracted_rootfs/
```

## Quick Start Guide

### 1. Environment Setup (Docker - Recommended)
```bash
# Run Docker setup script
./docker_analysis_setup.sh

# Enter the container
docker exec -it firmware-analysis bash
```

### 2. Native Installation
```bash
# Install core tools (Debian/Ubuntu)
sudo apt update
sudo apt install -y binwalk squashfs-tools yara checksec python3-pip

# Install Python tools
pip3 install binwalk yara-python cve-bin-tool
```

### 3. Basic Analysis Workflow
```bash
# Quick scan of firmware
./quick_scan.sh firmware.bin

# Full extraction
./extract_firmware.sh firmware.bin

# Analyze extracted filesystem
python3 credential_harvester.py _firmware.bin.extracted/squashfs-root

# Binary security audit
./binary_security_audit.sh _firmware.bin.extracted/squashfs-root

# CVE vulnerability scanning
./cve_scanner.sh --scan _firmware.bin.extracted/squashfs-root
```

## Supported Firmware Formats

### Standard Formats
- `.bin`, `.img` - Raw binary images
- `.elf` - ELF executables
- `.tar`, `.gz`, `.bz2`, `.xz`, `.lzma`, `.7z`, `.rar`, `.zip` - Compressed archives

### Filesystem Images
- `.squashfs`, `.sqsh` - SquashFS filesystems
- `.jffs2` - JFFS2 filesystems
- `.ubi`, `.ubifs` - UBI/UBIFS filesystems
- `.yaffs2` - YAFFS2 filesystems
- `.cramfs` - CramFS filesystems
- `.cpio`, `.cpio.gz` - CPIO archives

### Kernel Images
- `.vmlinuz`, `.zImage`, `uImage` - Compressed kernel images

### Vendor-Specific Formats
- `.nuzip` - Vendor container (ZIP + JSON metadata)
- `.trx` - Router firmware format
- `.enc`, `.encrypted` - Encrypted firmware
- `.cap`, `.pkg`, `.apk` - Container formats
- `.rom`, `.efi` - ROM/UEFI firmware
- `.sys`, `.chk`, `.dlf`, `.rbi` - Router/vendor formats

## Tool Requirements

### Core Tools
- `binwalk` - Firmware extraction and signature scanning
- `file` - File type identification
- `strings` - String extraction from binaries
- `grep` - Pattern searching

### Filesystem Tools
- `unsquashfs` - SquashFS extraction
- `jffs2reader` - JFFS2 extraction
- `ubireader` - UBI/UBIFS extraction
- `cpio` - CPIO archive extraction

### Security Analysis Tools
- `checksec` - Binary security hardening checks
- `cve-bin-tool` - Automated CVE vulnerability scanning
- `yara` - Malware signature matching
- `python3` - Scripting and automation

### Optional Tools
- `Ghidra` - Reverse engineering
- `radare2` - Binary analysis
- `hexdump` - Hexadecimal display

## Common Use Cases

### Quick Security Assessment
```bash
# Fast analysis to identify critical issues
./quick_scan.sh suspicious_firmware.bin
```

### Comprehensive Analysis
```bash
# Full extraction and analysis pipeline
./extract_firmware.sh router.img
cd _router.img.extracted/squashfs-root
python3 ../../../credential_harvester.py .
./../../../binary_security_audit.sh .
```

### Docker Isolation
```bash
# Use Docker for safe analysis environment
./docker_analysis_setup.sh
docker exec -it firmware-analysis bash
cd /workspace
# Copy firmware and analyze
```

### Encrypted Firmware
```bash
# Detect encryption before attempting extraction
./quick_scan.sh encrypted.bin
# Check entropy analysis output
# If entropy ≈ 1.0, firmware is encrypted
```

## Troubleshooting

### Permission Issues
```bash
# Make scripts executable
chmod +x scripts/*.sh

# Run extraction with sudo if needed
sudo ./extract_firmware.sh firmware.bin
```

### Missing Tools
```bash
# Install all dependencies
sudo apt install -y binwalk squashfs-tools ubireader \
    jffs2reader yara checksec python3-pip

# Install Python packages
pip3 install binwalk yara-python
```

### Docker Issues
```bash
# Remove existing container
docker rm -f firmware-analysis

# Re-run setup
./docker_analysis_setup.sh
```

### Extraction Failures
```bash
# Check if firmware is encrypted
binwalk -E firmware.bin

# Try alternative extraction methods
binwalk -u firmware.bin  # Extract compressed layers
binwalk -e firmware.bin  # Simple extraction
```

## Best Practices

1. **Always work in isolated environments** - Use Docker or VMs
2. **Verify firmware integrity** - Check hash values before analysis
3. **Start with quick scan** - Use `quick_scan.sh` before full analysis
4. **Document findings** - Reports are automatically generated with timestamps
5. **Check encryption first** - Entropy analysis prevents wasted time
6. **Use specialized tools** - Format-specific tools work better than generic ones
7. **Analyze binaries** - Don't forget to check SUID binaries and security hardening
8. **Search for credentials** - Always run credential harvester on extracted filesystems

## Contributing

When adding new scripts:
1. Follow the existing naming convention
2. Include usage examples in comments
3. Add error handling and validation
4. Generate timestamped output directories
5. Provide clear terminal output and progress indicators

## License

These scripts are part of the IoT Firmware Static Analysis skill and follow the same license (Apache-2.0).