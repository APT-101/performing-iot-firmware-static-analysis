#!/bin/bash
# Enhanced Binary security audit script for firmware analysis
# This script performs comprehensive security checks on binaries in extracted firmware
# Usage: ./binary_security_audit.sh <rootfs_directory>

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${BLUE}[*]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
}

ROOTFS="$1"

if [ -z "$ROOTFS" ]; then
    echo "Usage: $0 <rootfs_directory>"
    echo "Example: $0 _firmware.bin.extracted/squashfs-root"
    echo "         $0 extracted_rootfs"
    exit 1
fi

if [ ! -d "$ROOTFS" ]; then
    log_error "Directory '$ROOTFS' not found"
    exit 1
fi

echo "╔════════════════════════════════════════════════════════════╗"
echo "║       Enhanced IoT Firmware Binary Security Audit            ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "Target rootfs: $ROOTFS"
echo "Date: $(date)"
echo ""

# Create output directory
OUTPUT_DIR="binary_audit_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTPUT_DIR"

log_info "Analysis results will be saved to: $OUTPUT_DIR"
echo ""

# Function to check if checksec is available
check_checksec() {
    # Method 1: pwntools checksec
    if command -v pwn &> /dev/null; then
        if pwn checksec --help &> /dev/null 2>&1; then
            echo "pwn"
            return 0
        fi
    fi

    # Method 2: system checksec
    if command -v checksec &> /dev/null; then
        if checksec --version &> /dev/null 2>&1 || checksec --help &> /dev/null 2>&1; then
            echo "system"
            return 0
        fi
    fi

    # Method 3: local checksec
    if [ -f "/usr/local/bin/checksec" ]; then
        echo "local"
        return 0
    fi

    echo "none"
    return 1
}

# Function to run checksec on a binary
run_checksec() {
    local binary="$1"
    local method="$2"
    local output_file="$3"

    case "$method" in
        "pwn")
            pwn checksec "$binary" > "$output_file" 2>&1
            ;;
        "system")
            checksec --file="$binary" > "$output_file" 2>&1
            ;;
        "local")
            /usr/local/bin/checksec --file="$binary" > "$output_file" 2>&1
            ;;
        *)
            echo "checksec not available for $binary" > "$output_file"
            return 1
            ;;
    esac
}

# Detect checksec method
CHECKSEC_METHOD=$(check_checksec)
if [ "$CHECKSEC_METHOD" != "none" ]; then
    log_success "Checksec available via: $CHECKSEC_METHOD"
else
    log_warning "Checksec not available, will use alternative methods"
fi

# Phase 1: Find all ELF binaries
echo "═════════════════════════════════════════════════════════════"
echo "1. ELF BINARY DISCOVERY"
echo "═════════════════════════════════════════════════════════════"
BINARIES_FILE="$OUTPUT_DIR/binaries.txt"
log_info "Finding ELF binaries..."
find "$ROOTFS" -type f -exec file {} \; | grep ELF | cut -d: -f1 > "$BINARIES_FILE"
BINARY_COUNT=$(wc -l < "$BINARIES_FILE")
log_success "Found $BINARY_COUNT ELF binaries"
echo "  List saved to: $BINARIES_FILE"
echo ""

# Phase 2: SUID/SGID binary analysis
echo "═════════════════════════════════════════════════════════════"
echo "2. PRIVILEGE ESCALATION ANALYSIS"
echo "═════════════════════════════════════════════════════════════"
SUID_FILE="$OUTPUT_DIR/suid_binaries.txt"
SGID_FILE="$OUTPUT_DIR/sgid_binaries.txt"

log_info "Checking for SUID binaries..."
find "$ROOTFS" -perm -4000 -type f -exec ls -la {} \; > "$SUID_FILE" 2>/dev/null || true
SUID_COUNT=$(wc -l < "$SUID_FILE")
log_success "Found $SUID_COUNT SUID binaries"

log_info "Checking for SGID binaries..."
find "$ROOTFS" -perm -2000 -type f -exec ls -la {} \; > "$SGID_FILE" 2>/dev/null || true
SGID_COUNT=$(wc -l < "$SGID_FILE")
log_success "Found $SGID_COUNT SGID binaries"

if [ $SUID_COUNT -gt 0 ] || [ $SGID_COUNT -gt 0 ]; then
    log_warning "Privilege escalation binaries found - manual review recommended"
fi
echo ""

# Phase 3: Binary security analysis
echo "═════════════════════════════════════════════════════════════"
echo "3. BINARY SECURITY ANALYSIS"
echo "═════════════════════════════════════════════════════════════"

if [ "$CHECKSEC_METHOD" != "none" ]; then
    CHECKSEC_OUTPUT="$OUTPUT_DIR/checksec_results.txt"
    log_info "Running checksec on all binaries..."

    # Analyze first 20 binaries (for performance)
    head -20 "$BINARIES_FILE" | while read binary; do
        if [ -f "$binary" ]; then
            log_info "Analyzing: $binary"
            run_checksec "$binary" "$CHECKSEC_METHOD" "$OUTPUT_DIR/checksec_$(basename "$binary").txt"
        fi
    done

    log_success "Checksec analysis completed"
else
    log_warning "Checksec not available, using readelf for basic analysis..."
    # Fallback to readelf analysis
    head -10 "$BINARIES_FILE" | while read binary; do
        if [ -f "$binary" ]; then
            log_info "Analyzing: $binary"
            readelf -l "$binary" > "$OUTPUT_DIR/readelf_$(basename "$binary").txt" 2>&1 || true
        fi
    done
fi
echo ""

# Phase 4: Dangerous function scanning
echo "═════════════════════════════════════════════════════════════"
echo "4. DANGEROUS FUNCTION SCANNING"
echo "═════════════════════════════════════════════════════════════"
DANGEROUS_FUNCS="$OUTPUT_DIR/dangerous_functions.txt"
log_info "Scanning for dangerous functions..."

DANGEROUS_PATTERNS=(
    "strcpy"
    "sprintf"
    "gets"
    "system"
    "exec"
    "popen"
    "malloc"
    "free"
)

head -20 "$BINARIES_FILE" | while read binary; do
    if [ -f "$binary" ]; then
        log_info "Scanning: $(basename "$binary")"
        for func in "${DANGEROUS_PATTERNS[@]}"; do
            if strings "$binary" | grep -q "$func"; then
                echo "$binary: $func" >> "$DANGEROUS_FUNCS"
            fi
        done
    fi
done

DANGEROUS_COUNT=$(wc -l < "$DANGEROUS_FUNCS")
log_success "Found $DANGEROUS_COUNT dangerous function references"
echo ""

# Phase 5: Version and CVE analysis
echo "═════════════════════════════════════════════════════════════"
echo "5. VERSION AND CVE ANALYSIS"
echo "═════════════════════════════════════════════════════════════"
VERSION_FILE="$OUTPUT_DIR/version_info.txt"
log_info "Extracting version information..."

# Check for BusyBox
if grep -q "busybox" "$BINARIES_FILE"; then
    log_info "Checking BusyBox version..."
    BUSYBOX_BINARY=$(grep "busybox" "$BINARIES_FILE" | head -1)
    if [ -f "$BUSYBOX_BINARY" ]; then
        strings "$BUSYBOX_BINARY" | grep -i "busybox v" >> "$VERSION_FILE" || true
    fi
fi

# Check for OpenSSL
log_info "Checking OpenSSL version..."
strings "$ROOTFS"/lib*/*.so* 2>/dev/null | grep -i "openssl" | grep -i "version" >> "$VERSION_FILE" || true

# Check for GCC version
log_info "Checking GCC version..."
for binary in $(head -5 "$BINARIES_FILE"); do
    if [ -f "$binary" ]; then
        GCC_VERSION=$(strings "$binary" | grep -E "GCC:.*GNU" | head -1)
        if [ -n "$GCC_VERSION" ]; then
            echo "$binary: $GCC_VERSION" >> "$VERSION_FILE"
        fi
    fi
done

log_success "Version information extracted"
echo ""

# Phase 6: Strings analysis
echo "═════════════════════════════════════════════════════════════"
echo "6. STRINGS AND HARD CODED DATA ANALYSIS"
echo "═════════════════════════════════════════════════════════════"
STRINGS_FILE="$OUTPUT_DIR/strings_analysis.txt"
log_info "Extracting interesting strings..."

# Search for credentials
log_info "Searching for credential patterns..."
for binary in $(head -10 "$BINARIES_FILE"); do
    if [ -f "$binary" ]; then
        echo "=== $binary ===" >> "$STRINGS_FILE"
        strings "$binary" | grep -E "password|passwd|secret|key|token|login" | head -5 >> "$STRINGS_FILE" || true
        echo "" >> "$STRINGS_FILE"
    fi
done

# Search for IP addresses
log_info "Searching for IP addresses..."
for binary in $(head -10 "$BINARIES_FILE"); do
    if [ -f "$binary" ]; then
        IPS=$(strings "$binary" | grep -E "^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$" | head -3)
        if [ -n "$IPS" ]; then
            echo "$binary:" >> "$STRINGS_FILE"
            echo "$IPS" >> "$STRINGS_FILE"
            echo "" >> "$STRINGS_FILE"
        fi
    fi
done

log_success "Strings analysis completed"
echo ""

# Phase 7: Summary report
echo "═════════════════════════════════════════════════════════════"
echo "7. SUMMARY REPORT"
echo "═════════════════════════════════════════════════════════════"
SUMMARY_FILE="$OUTPUT_DIR/summary_report.txt"

{
    echo "═════════════════════════════════════════════════════════════"
    echo "IoT Firmware Binary Security Audit Summary"
    echo "═════════════════════════════════════════════════════════════"
    echo ""
    echo "Analysis Date: $(date)"
    echo "Target RootFS: $ROOTFS"
    echo ""
    echo "Binary Statistics:"
    echo "  Total ELF Binaries: $BINARY_COUNT"
    echo "  SUID Binaries: $SUID_COUNT"
    echo "  SGID Binaries: $SGID_COUNT"
    echo "  Dangerous Function References: $DANGEROUS_COUNT"
    echo ""
    echo "Tool Status:"
    if [ "$CHECKSEC_METHOD" != "none" ]; then
        echo "  Checksec: Available ($CHECKSEC_METHOD)"
    else
        echo "  Checksec: Not available (used readelf fallback)"
    fi
    echo ""
    echo "Risk Assessment:"

    # Calculate risk score
    RISK_SCORE=0
    if [ $SUID_COUNT -gt 5 ]; then
        echo "  ⚠️  High SUID binary count ($SUID_COUNT)"
        ((RISK_SCORE+=3))
    elif [ $SUID_COUNT -gt 0 ]; then
        echo "  ⚠️  Some SUID binaries found ($SUID_COUNT)"
        ((RISK_SCORE+=1))
    fi

    if [ $DANGEROUS_COUNT -gt 20 ]; then
        echo "  🔴 High dangerous function usage ($DANGEROUS_COUNT)"
        ((RISK_SCORE+=3))
    elif [ $DANGEROUS_COUNT -gt 0 ]; then
        echo "  ⚠️  Some dangerous functions found ($DANGEROUS_COUNT)"
        ((RISK_SCORE+=1))
    fi

    echo ""
    echo "Overall Risk Score: $RISK_SCORE"
    if [ $RISK_SCORE -ge 6 ]; then
        echo "Risk Level: 🔴 HIGH"
    elif [ $RISK_SCORE -ge 3 ]; then
        echo "Risk Level: ⚠️  MEDIUM"
    else
        echo "Risk Level: 🟢 LOW"
    fi

    echo ""
    echo "Generated Files:"
    echo "  - Binary List: $BINARIES_FILE"
    echo "  - SUID Binaries: $SUID_FILE"
    echo "  - SGID Binaries: $SGID_FILE"
    echo "  - Checksec Results: $CHECKSEC_OUTPUT"
    echo "  - Dangerous Functions: $DANGEROUS_FUNCS"
    echo "  - Version Info: $VERSION_FILE"
    echo "  - Strings Analysis: $STRINGS_FILE"

} | tee "$SUMMARY_FILE"

log_success "Summary report generated: $SUMMARY_FILE"
echo ""

# Final summary
echo "═════════════════════════════════════════════════════════════"
log_success "Binary security audit completed!"
echo ""
echo "Results saved to: $OUTPUT_DIR"
echo "Key files to review:"
echo "  - $SUMMARY_FILE"
echo "  - $SUID_FILE"
echo "  - $DANGEROUS_FUNCS"
echo ""
echo "Next steps:"
echo "  1. Review SUID/SGID binaries for privilege escalation risks"
echo "  2. Analyze dangerous function usage for buffer overflows"
echo "  3. Check version information for known CVEs"
echo "  4. Examine strings for hardcoded credentials"
echo ""

exit 0