#!/bin/bash
# Quick firmware security scan script
# This script performs a fast security assessment of firmware files
# Usage: ./quick_scan.sh <firmware_file>

set -e

FIRMWARE="$1"

if [ -z "$FIRMWARE" ]; then
    echo "Usage: $0 <firmware_file>"
    echo "Example: $0 firmware.bin"
    echo "         $0 router.img"
    echo "         $0 update.trx"
    exit 1
fi

if [ ! -f "$FIRMWARE" ]; then
    echo "Error: File '$FIRMWARE' not found"
    exit 1
fi

echo "╔════════════════════════════════════════════════════════════╗"
echo "║       IoT Firmware Quick Security Scan                      ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "Target: $FIRMWARE"
echo "Date: $(date)"
echo ""

# Check required tools
for tool in file binwalk md5sum sha256sum; do
    if ! command -v $tool &> /dev/null; then
        echo "[!] Required tool not found: $tool"
        echo "    Install with: apt install $tool"
        exit 1
    fi
done

# Basic firmware information
echo "═════════════════════════════════════════════════════════════"
echo "1. FIRMWARE INFORMATION"
echo "═════════════════════════════════════════════════════════════"
file "$FIRMWARE"
echo ""
echo "File size: $(ls -lh "$FIRMWARE" | awk '{print $5}')"
echo ""

# Hash values
echo "═════════════════════════════════════════════════════════════"
echo "2. HASH VALUES"
echo "═════════════════════════════════════════════════════════════"
echo "MD5:    $(md5sum "$FIRMWARE" | awk '{print $1}')"
echo "SHA256: $(sha256sum "$FIRMWARE" | awk '{print $1}')"
echo ""

# File extension detection
EXT="${FIRMWARE##*.}"
echo "═════════════════════════════════════════════════════════════"
echo "3. FORMAT DETECTION"
echo "═════════════════════════════════════════════════════════════"
echo "File extension: .$EXT"

case "$EXT" in
    nuzip)
        echo "⚠️  .nuzip format detected - vendor container with ZIP + JSON"
        echo "   This format requires special extraction handling"
        ;;
    enc|encrypted)
        echo "⚠️  Encrypted firmware detected"
        echo "   Entropy analysis will show encryption status"
        ;;
    squashfs|jffs2|ubi|ubifs|yaffs2|cramfs)
        echo "✓ Filesystem image detected"
        echo "   Requires specialized extraction tools"
        ;;
    *)
        echo "✓ Standard or unknown format"
        ;;
esac
echo ""

# Entropy analysis
echo "═════════════════════════════════════════════════════════════"
echo "4. ENTROPY ANALYSIS (Encryption Detection)"
echo "═════════════════════════════════════════════════════════════"
echo "Checking for encryption or compression..."
ENTROPY_OUTPUT=$(mktemp)
if binwalk -E "$FIRMWARE" > "$ENTROPY_OUTPUT" 2>&1; then
    echo "Entropy analysis complete"
    echo ""
    # Display first 20 lines of entropy output
    head -20 "$ENTROPY_OUTPUT"
    echo ""
    echo "📊 Entropy Analysis Summary:"
    if grep -q "Entropy: 1.0" "$ENTROPY_OUTPUT"; then
        echo "⚠️  WARNING: High entropy detected - firmware may be encrypted!"
    elif grep -q "Entropy: 0.9" "$ENTROPY_OUTPUT"; then
        echo "⚠️  CAUTION: High entropy detected - firmware may be compressed"
    else
        echo "✓ Normal entropy - firmware appears unencrypted"
    fi
else
    echo "⚠️  Entropy analysis failed"
fi
rm -f "$ENTROPY_OUTPUT"
echo ""

# Initial scan
echo "═════════════════════════════════════════════════════════════"
echo "5. SIGNATURE SCAN"
echo "═════════════════════════════════════════════════════════════"
echo "Scanning for embedded files and signatures..."
SCAN_OUTPUT=$(mktemp)
if binwalk "$FIRMWARE" > "$SCAN_OUTPUT" 2>&1; then
    echo "Scan complete"
    echo ""
    # Display scan results
    cat "$SCAN_OUTPUT"

    # Count signatures found
    SIGNATURE_COUNT=$(grep -c "^DECIMAL" "$SCAN_OUTPUT" || echo "0")
    echo ""
    echo "📊 Signature Scan Summary:"
    if [ "$SIGNATURE_COUNT" -gt 0 ]; then
        echo "✓ Found $SIGNATURE_COUNT embedded signatures"
    else
        echo "⚠️  No obvious signatures found - may be custom format"
    fi
else
    echo "⚠️  Signature scan failed"
fi
rm -f "$SCAN_OUTPUT"
echo ""

# Extraction attempt
echo "═════════════════════════════════════════════════════════════"
echo "6. EXTRACTION ATTEMPT"
echo "═════════════════════════════════════════════════════════════"

# Check if firmware appears encrypted
if binwalk -E "$FIRMWARE" 2>/dev/null | grep -q "Entropy: 1.0"; then
    echo "⚠️  Firmware appears to be encrypted - skipping extraction"
    echo "   Manual decryption may be required"
elif binwalk -E "$FIRMWARE" 2>/dev/null | grep -q "Entropy: 0.9"; then
    echo "⚠️  Firmware appears to be highly compressed"
    echo "   Attempting extraction anyway..."
    EXTRACT_DIR="_${FIRMWARE}.extracted"
    echo "[*] Extracting to: $EXTRACT_DIR"
    if binwalk -Me "$FIRMWARE" --run-as=root > /tmp/extract.log 2>&1; then
        echo "✓ Extraction initiated - check $EXTRACT_DIR for results"
    else
        echo "⚠️  Extraction may have failed - check logs"
    fi
else
    echo "✓ Firmware appears unencrypted - attempting extraction..."
    EXTRACT_DIR="_${FIRMWARE}.extracted"
    echo "[*] Extracting to: $EXTRACT_DIR"
    if binwalk -Me "$FIRMWARE" --run-as=root > /tmp/extract.log 2>&1; then
        echo "✓ Extraction initiated - check $EXTRACT_DIR for results"

        # Wait a bit and check if extraction directory was created
        sleep 2
        if [ -d "$EXTRACT_DIR" ]; then
            echo "✓ Extraction directory created successfully"

            # Look for filesystem markers
            echo "[*] Searching for extracted filesystem..."
            for marker in squashfs-root extracted-root filesystem rootfs; do
                if [ -d "$EXTRACT_DIR/$marker" ]; then
                    echo "✓ Found root filesystem: $EXTRACT_DIR/$marker"
                    echo "   Ready for detailed analysis"
                    break
                fi
            done
        fi
    else
        echo "⚠️  Extraction failed - firmware may use custom format"
    fi
fi
echo ""

# Summary and recommendations
echo "═════════════════════════════════════════════════════════════"
echo "7. QUICK SCAN SUMMARY"
echo "═════════════════════════════════════════════════════════════"
echo ""
echo "Firmware: $FIRMWARE"
echo "Format: .$EXT"
echo "Size: $(ls -lh "$FIRMWARE" | awk '{print $5}')"
echo ""

echo "Next Steps:"
echo "1. Review entropy analysis results above"
echo "2. Check extracted directory (if created): ${EXTRACT_DIR:-<none>}"
echo "3. Run full analysis: ./extract_firmware.sh $FIRMWARE"
echo "4. Use credential harvester: python3 credential_harvester.py <rootfs>"
echo "5. Analyze binaries with: checksec --file=<binary>"
echo ""

echo "For detailed analysis, use the full extraction script:"
echo "  ./extract_firmware.sh $FIRMWARE"
echo ""

echo "[+] Quick scan complete!"
echo "    Results saved in current directory"
