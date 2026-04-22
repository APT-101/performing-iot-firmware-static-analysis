#!/bin/bash
# Automated firmware extraction and analysis script
# Usage: ./extract_firmware.sh <firmware_file>
# Supports various firmware formats: .bin, .img, .trx, .enc, .cap, etc.

if [ -z "$1" ]; then
    echo "Usage: $0 <firmware_file>"
    echo "Example: $0 firmware.bin"
    echo "         $0 router.img"
    echo "         $0 update.trx"
    exit 1
fi

FIRMWARE="$1"
OUTPUT_DIR="firmware_analysis_$(date +%Y%m%d_%H%M%S)"

echo "Starting firmware analysis for: $FIRMWARE"
echo "Output directory: $OUTPUT_DIR"

# Check if file exists
if [ ! -f "$FIRMWARE" ]; then
    echo "Error: File '$FIRMWARE' not found"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Basic firmware information
echo "=== Firmware Information ===" > "$OUTPUT_DIR/firmware_info.txt"
echo "File: $FIRMWARE" >> "$OUTPUT_DIR/firmware_info.txt"
echo "Size: $(ls -lh "$FIRMWARE" | awk '{print $5}')" >> "$OUTPUT_DIR/firmware_info.txt"
echo "MD5: $(md5sum "$FIRMWARE" | awk '{print $1}')" >> "$OUTPUT_DIR/firmware_info.txt"
echo "SHA256: $(sha256sum "$FIRMWARE" | awk '{print $1}')" >> "$OUTPUT_DIR/firmware_info.txt"
file "$FIRMWARE" >> "$OUTPUT_DIR/firmware_info.txt"

# Detect file extension and suggest specialized tools
EXT="${FIRMWARE##*.}"
echo "File extension detected: .$EXT" >> "$OUTPUT_DIR/firmware_info.txt"

case "$EXT" in
    nuzip)
        echo "Note: .nuzip format detected (vendor container with ZIP + JSON)."
        echo "Attempting to extract .nuzip container..."
        # Extract .nuzip container
        mkdir -p nuzip_temp
        unzip -o "$FIRMWARE" -d nuzip_temp/ 2>/dev/null

        if [ -d "nuzip_temp" ]; then
            cd nuzip_temp
            # Look for firmware ZIP file
            zip_file=$(ls *.zip 2>/dev/null | head -1)
            if [ -n "$zip_file" ]; then
                echo "Found firmware ZIP: $zip_file"
                echo "Extracting firmware from ZIP..."
                mkdir -p firmware_from_zip
                unzip -o "$zip_file" -d firmware_from_zip/

                # Check for metadata JSON
                json_file=$(ls *.json 2>/dev/null | head -1)
                if [ -n "$json_file" ]; then
                    echo "Found metadata JSON: $json_file"
                    echo "Metadata preview:"
                    head -20 "$json_file"
                fi
            fi
            cd ..
            echo "NUZIP extraction completed. Check nuzip_temp/ directory."
        fi
        ;;
    squashfs|sqsh)
        echo "Note: SquashFS filesystem detected. Will use unsquashfs for extraction." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    jffs2)
        echo "Note: JFFS2 filesystem detected. Binwalk will attempt extraction." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    ubi|ubifs)
        echo "Note: UBI/UBIFS filesystem detected. May need ubireader tools." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    yaffs2)
        echo "Note: YAFFS2 filesystem detected. Specialized tools may be needed." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    cramfs)
        echo "Note: CramFS filesystem detected. Will use cramfsck for extraction." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    cpio)
        echo "Note: CPIO archive detected. Will use cpio for extraction." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    vmlinuz|zImage|uImage)
        echo "Note: Kernel image detected. Binwalk will attempt to decompress and extract." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    elf)
        echo "Note: ELF executable detected. Binary analysis recommended." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    dtb)
        echo "Note: Device Tree Blob detected. Use dtc to decompile: dtc -I dtb -O dts" >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    trx)
        echo "Note: TRX format detected. You may need specialized TRX extraction tools." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    enc|encrypted)
        echo "Warning: Encrypted firmware detected. Entropy analysis will show encryption status." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    cap|pkg|apk)
        echo "Note: Container format detected. Binwalk will attempt to extract layers." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    rom|efi)
        echo "Note: ROM/UEFI firmware detected. Consider using UEFITool for analysis." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    sys|chk|dlf|rbi)
        echo "Note: Router/vendor-specific format detected. Binwalk extraction recommended." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
    tar|gz|bz2|xz|lzma|7z|rar|zip)
        echo "Note: Compressed archive detected. Will extract first, then analyze contents." >> "$OUTPUT_DIR/firmware_info.txt"
        ;;
esac

# Entropy analysis
echo "Running entropy analysis..."
binwalk -E "$FIRMWARE" > "$OUTPUT_DIR/entropy_analysis.txt"

# Initial scan
echo "Running initial binwalk scan..."
binwalk "$FIRMWARE" > "$OUTPUT_DIR/binwalk_scan.txt"

# Try to unpack vendor-specific containers first
echo "Attempting to extract vendor containers..."
binwalk -u "$FIRMWARE" 2>/dev/null

# Recursive extraction
echo "Extracting filesystem..."
binwalk -Me "$FIRMWARE" --run-as=root > "$OUTPUT_DIR/extraction_log.txt" 2>&1

# Check if extraction was successful
EXTRACTED_BASE="_${FIRMWARE}"
if [ -d "$EXTRACTED_BASE.extracted" ]; then
    echo "Filesystem extracted successfully to $EXTRACTED_BASE.extracted/"

    # Find the extracted root filesystem
    cd "$EXTRACTED_BASE.extracted"

    # Look for common filesystem indicators
    for dir in squashfs-root extracted-root filesystem rootfs; do
        if [ -d "$dir" ]; then
            echo "Found root filesystem at: $dir"
            ln -sf "$(pwd)/$dir" "../$OUTPUT_DIR/rootfs"
            break
        fi
    done

    cd ..
else
    echo "Warning: Standard extraction did not find obvious filesystem markers."
    echo "The firmware may be encrypted or use a vendor-specific format."
    echo "Check entropy_analysis.txt for encryption indicators."
fi

echo "Analysis complete. Results saved to: $OUTPUT_DIR"
echo "Next steps:"
echo "1. Review $OUTPUT_DIR/firmware_info.txt"
echo "2. Check entropy analysis at $OUTPUT_DIR/entropy_analysis.txt"
echo "3. Navigate to extracted filesystem: cd $EXTRACTED_BASE.extracted/"
echo ""
echo "If extraction failed, consider:"
echo "- Vendor-specific decryption tools for .$EXT files"
echo "- Check for encryption in entropy_analysis.txt"
echo "- Research firmware format for your device vendor"
