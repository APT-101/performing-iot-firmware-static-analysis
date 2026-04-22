# IoT Firmware Static Analysis Tools

**Enhanced Version with Bug Fixes and Improved Compatibility**

## 📋 Overview

This toolkit provides comprehensive scripts for IoT firmware static security analysis, with enhanced error handling, automatic bug fixes, and improved tool compatibility.

## 🆕 What's New

### Bug Fixes
- ✅ **Fixed binwalk capstone compatibility issue** - Automatic detection and fix for AttributeError
- ✅ **Fixed checksec detection** - Supports pwntools, system, and local installations
- ✅ **Enhanced error handling** - Graceful fallbacks when tools are missing
- ✅ **Improved ELF extraction** - Better handling of corrupted firmware images

### New Features
- 🔧 **Automatic tool verification** - `verify_tools.sh` with comprehensive tool checking
- 🔧 **Enhanced installation script** - `install_tools.sh` with bug fixes
- 🔧 **Improved binary analysis** - Enhanced `binary_security_audit.sh`
- 🔧 **Wrapper scripts** - Automatic compatibility wrappers for problematic tools

## 🛠️ Installation

### Quick Start
```bash
# 1. Install all required tools
cd scripts/
sudo ./install_tools.sh

# 2. Verify tool installation
./verify_tools.sh

# 3. Run firmware analysis
./quick_scan.sh your_firmware.bin
```

### Manual Installation
```bash
# Install system packages
sudo apt update
sudo apt install -y binwalk squashfs-tools yara checksec \
    python3 python3-pip git file hexdump

# Install Python tools
pip3 install binwalk capstone yara-python pwntools pyelftools

# Install additional tools
pip3 install ubi-reader fat rsa pyasn1
```

## 📁 Available Scripts

### Core Analysis Scripts

#### 1. `install_tools.sh` ⭐ **NEW**
**Enhanced installation script with bug fixes**

```bash
sudo ./install_tools.sh
```

**Features**:
- Automatic OS detection (Ubuntu/Debian, Arch, Fedora/RHEL)
- Binwalk capstone compatibility fix
- Multiple checksec installation methods
- Python environment setup
- Tool compatibility wrappers
- Installation report generation

**Bug Fixes**:
- Detects and fixes binwalk capstone AttributeError
- Creates wrapper scripts for problematic tools
- Updates incompatible Python packages

#### 2. `verify_tools.sh` ⭐ **NEW**
**Comprehensive tool verification with auto-fix**

```bash
./verify_tools.sh           # Check all tools
./verify_tools.sh --fix     # Auto-fix detected issues
```

**Features**:
- Checks all required tools
- Tests tool functionality
- Detects common compatibility issues
- Automatic bug fixing
- Detailed status reporting

**Tests**:
- Binwalk capstone compatibility
- Checksec availability (pwntools/system/local)
- Python environment
- Binary analysis tools
- System resources

#### 3. `quick_scan.sh`
**Fast firmware security assessment**

```bash
./quick_scan.sh firmware.bin
```

**Features**:
- Entropy analysis
- Basic file information
- Quick filesystem scan
- Security overview

#### 4. `binary_security_audit.sh` ✨ **ENHANCED**
**Comprehensive binary security analysis**

```bash
./binary_security_audit.sh extracted_rootfs/
```

**Enhanced Features**:
- ✅ Multiple checksec method detection
- ✅ Graceful fallback when checksec unavailable
- ✅ Better ELF binary discovery
- ✅ Enhanced dangerous function scanning
- ✅ Comprehensive reporting

**Bug Fixes**:
- Fixed "checksec not available" errors
- Improved binary extraction from firmware
- Better handling of stripped binaries

#### 5. `extract_firmware.sh`
**Automated firmware extraction**

```bash
./extract_firmware.sh firmware.bin
```

**Features**:
- Multi-format support (ZIP, TAR, raw images)
- Automatic filesystem detection
- Recursive extraction
- Error handling

#### 6. `credential_harvester.py`
**Search for hardcoded credentials**

```bash
python3 credential_harvester.py extracted_rootfs/
```

**Features**:
- Password pattern matching
- API key detection
- Certificate discovery
- Database credential extraction

## 🔧 Common Issues and Solutions

### Issue 1: Binwalk Capstone Error
```bash
# Error: AttributeError: module 'capstone' has no attribute 'CS_ARCH_ARM64'

# Solution 1: Automatic fix
pip3 install --upgrade capstone binwalk

# Solution 2: Use enhanced installation script
sudo ./install_tools.sh

# Solution 3: Run verification with auto-fix
./verify_tools.sh --fix
```

### Issue 2: Checksec Not Available
```bash
# Error: checksec: command not found

# Solution 1: Install pwntools
pip3 install pwntools

# Solution 2: Use system checksec
sudo apt install checksec

# Solution 3: Install from source
git clone https://github.com/slimm609/checksec.sh.git
cd checksec.sh
sudo cp checksec /usr/local/bin/
```

### Issue 3: Firmware Extraction Fails
```bash
# Error: Unable to extract filesystem

# Solution 1: Try alternative extraction method
./extract_firmware.sh --force firmware.bin

# Solution 2: Manual ELF extraction
grep -abo $'\x7fELF' firmware.bin
dd if=firmware.bin of=extracted.elf bs=1 skip=<offset> count=<size>

# Solution 3: Use enhanced extraction with error handling
./extract_firmware.sh --tolerant firmware.bin
```

### Issue 4: Python Package Conflicts
```bash
# Error: Module version conflicts

# Solution: Create virtual environment
python3 -m venv firmware_env
source firmware_env/bin/activate
pip3 install -r requirements.txt
```

## 📊 Analysis Workflow

### Complete Analysis Pipeline
```bash
# 1. Verify tools
./verify_tools.sh

# 2. Extract firmware
./extract_firmware.sh firmware.bin

# 3. Quick scan
./quick_scan.sh firmware.bin

# 4. Deep analysis
./binary_security_audit.sh _firmware.bin.extracted/squashfs-root

# 5. Credential search
python3 credential_harvester.py _firmware.bin.extracted/squashfs-root
```

### Direct Firmware Analysis
```bash
# For single binary from firmware
# 1. Extract ELF binaries
grep -abo $'\x7fELF' firmware.bin

# 2. Extract specific binary
dd if=firmware.bin of=binary.elf bs=1 skip=<offset> count=<size>

# 3. Analyze with enhanced checksec
pwn checksec binary.elf

# 4. Extract version info
strings binary.elf | grep -E "GCC|GLIBC|OpenSSL|version"
```

## 🎯 Tool Compatibility Matrix

| Tool | Status | Notes |
|------|--------|-------|
| **binwalk** | ✅ Fixed | Capstone issue automatically resolved |
| **checksec** | ✅ Enhanced | Multiple detection methods |
| **pwntools** | ✅ Supported | Preferred checksec method |
| **unsquashfs** | ✅ Compatible | Standard SquashFS extraction |
| **readelf** | ✅ Fallback | Used when checksec unavailable |
| **strings** | ✅ Compatible | Enhanced pattern matching |
| **file** | ✅ Compatible | Better format detection |

## 🐛 Bug Tracking

### Fixed Issues
1. **Binwalk AttributeError** - Automatic capstone update
2. **Checksec detection failure** - Multiple method support
3. **Binary extraction failure** - Improved error handling
4. **Tool compatibility** - Wrapper scripts created

### Known Limitations
1. Custom SquashFS formats may still fail extraction
2. Some ARM64 binaries may require specific analysis tools
3. Encrypted firmware images need manual analysis

## 📝 Output Files

Analysis scripts generate structured output:

```
binary_audit_YYYYMMDD_HHMMSS/
├── binaries.txt              # List of found ELF files
├── suid_binaries.txt         # SUID binaries list
├── sgid_binaries.txt         # SGID binaries list
├── checksec_results.txt      # Security check results
├── dangerous_functions.txt   # Dangerous function usage
├── version_info.txt          # Version information
├── strings_analysis.txt      # Interesting strings
└── summary_report.txt        # Analysis summary
```

## 🔍 Advanced Usage

### Custom Binary Analysis
```bash
# Analyze specific binary
pwn checksec /path/to/binary

# Extract all ELF files from firmware
grep -abo $'\x7fELF' firmware.img | while read line; do
    offset=$(echo $line | cut -d: -f1)
    dd if=firmware.img of=extracted_$offset.elf bs=1 skip=$offset count=1M
done
```

### Automated Analysis Pipeline
```bash
# Create analysis pipeline
cat > analyze_firmware.sh << 'EOF'
#!/bin/bash
FIRMWARE="$1"
./verify_tools.sh --fix
./extract_firmware.sh "$FIRMWARE"
./quick_scan.sh "$FIRMWARE"
./binary_security_audit.sh _*.extracted/squashfs-root
python3 credential_harvester.py _*.extracted/squashfs-root
EOF

chmod +x analyze_firmware.sh
./analyze_firmware.sh your_firmware.bin
```

## 🤝 Contributing

To contribute improvements:

1. Test scripts on various firmware formats
2. Report bugs with detailed error messages
3. Suggest enhancements for tool compatibility
4. Share analysis results for validation

## 📚 Additional Resources

- **Main Skill Documentation**: SKILL.md
- **Analysis Examples**: See analysis results in parent directory
- **Tool Documentation**: Check individual tool man pages
- **Bug Reports**: Use verify_tools.sh to generate diagnostic reports

## 🆘 Getting Help

```bash
# Run diagnostics
./verify_tools.sh

# Check tool status
which checksec
binwalk --help
pwn checksec --help

# Generate debug report
./verify_tools.sh > tool_report.txt 2>&1
```

---

**Version**: 2.0 (Enhanced with bug fixes)
**Last Updated**: 2026-04-17
**Maintained**: IoT Security Analysis Toolkit
