#!/bin/bash
# Tool Verification and Bug Detection Script
# This script checks for common tool issues and provides automatic fixes

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Status tracking
TOTAL_CHECKS=0
PASSED_CHECKS=0
FAILED_CHECKS=0
WARNED_CHECKS=0

# Helper functions
log_header() {
    echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}\n"
}

log_test() {
    echo -e "${BLUE}[TEST]${NC} $1"
    ((TOTAL_CHECKS++))
}

log_pass() {
    echo -e "${GREEN}[✓]${NC} $1"
    ((PASSED_CHECKS++))
}

log_fail() {
    echo -e "${RED}[✗]${NC} $1"
    ((FAILED_CHECKS++))
}

log_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
    ((WARNED_CHECKS++))
}

log_info() {
    echo -e "${BLUE}[i]${NC} $1"
}

# Fix suggestions
suggest_fix() {
    local issue="$1"
    local fix="$2"

    echo ""
    log_info "Issue: $issue"
    log_info "Fix: $fix"
    echo ""
}

# Test 1: Check binwalk capstone compatibility
test_binwalk_capstone() {
    log_header "Testing Binwalk Capstone Compatibility"

    if ! command -v binwalk &> /dev/null; then
        log_fail "Binwalk not installed"
        suggest_fix "Binwalk missing" "Run: sudo apt install binwalk && pip3 install binwalk"
        return 1
    fi

    log_test "Testing binwalk functionality..."

    # Test binwalk with --help
    if binwalk --help &> /dev/null 2>&1; then
        log_pass "Binwalk basic functionality works"
    else
        log_fail "Binwalk has compatibility issues"
        suggest_fix "Binwalk capstone AttributeError" "Run: pip3 install --upgrade capstone binwalk"
        return 1
    fi

    # Test binwalk entropy analysis
    log_test "Testing binwalk entropy analysis..."
    local test_file=$(mktemp)
    echo "test" > "$test_file"

    if binwalk -E "$test_file" &> /dev/null 2>&1; then
        log_pass "Binwalk entropy analysis works"
    else
        log_warn "Binwalk entropy analysis may have issues"
        suggest_fix "Binwalk entropy analysis failed" "Update binwalk: pip3 install --upgrade binwalk"
    fi

    rm -f "$test_file"
}

# Test 2: Check checksec availability
test_checksec() {
    log_header "Testing Checksec Availability"

    # Method 1: pwntools
    log_test "Checking pwntools checksec..."
    if command -v pwn &> /dev/null; then
        if pwn checksec --help &> /dev/null 2>&1; then
            log_pass "Pwntools checksec available"
            log_info "Usage: pwn checksec <binary_file>"
        else
            log_warn "Pwntools installed but checksec not working"
            suggest_fix "Pwntools checksec issue" "Reinstall pwntools: pip3 install --upgrade pwntools"
        fi
    else
        log_fail "Pwntools not installed"
        suggest_fix "Missing pwntools" "Install: pip3 install pwntools"
    fi

    # Method 2: system checksec
    log_test "Checking system checksec..."
    if command -v checksec &> /dev/null; then
        # Check if it's the real checksec or a wrapper
        if checksec --version &> /dev/null 2>&1 || checksec --help &> /dev/null 2>&1; then
            log_pass "System checksec available"
        else
            log_warn "Checksec command exists but may be a wrapper"
        fi
    else
        log_warn "System checksec not found"
        suggest_fix "Missing checksec" "Install: sudo apt install checksec or use pwn checksec"
    fi

    # Method 3: local checksec
    log_test "Checking local checksec installation..."
    if [ -f "/usr/local/bin/checksec" ]; then
        log_pass "Local checksec found at /usr/local/bin/checksec"
    else
        log_info "No local checksec installation"
    fi
}

# Test 3: Check firmware extraction tools
test_extraction_tools() {
    log_header "Testing Firmware Extraction Tools"

    # SquashFS tools
    log_test "Checking unsquashfs..."
    if command -v unsquashfs &> /dev/null; then
        local version=$(unsquashfs --version 2>&1 | head -1)
        log_pass "Unsquashfs available: $version"
    else
        log_fail "Unsquashfs not installed"
        suggest_fix "Missing unsquashfs" "Install: sudo apt install squashfs-tools"
    fi

    # UBI tools
    log_test "Checking ubireader..."
    if command -v ubireader &> /dev/null; then
        log_pass "Ubireader available"
    else
        log_warn "Ubireader not installed"
        suggest_fix "Missing ubireader" "Install: pip3 install ubi-reader"
    fi

    # JFFS2 tools
    log_test "Checking jffs2reader..."
    if command -v jffs2reader &> /dev/null; then
        log_pass "JFFS2 reader available"
    else
        log_info "JFFS2 reader not installed (optional)"
    fi
}

# Test 4: Check Python environment
test_python_environment() {
    log_header "Testing Python Environment"

    # Python version
    log_test "Checking Python version..."
    if command -v python3 &> /dev/null; then
        local py_version=$(python3 --version | awk '{print $2}')
        local major=$(echo $py_version | cut -d. -f1)
        local minor=$(echo $py_version | cut -d. -f2)

        log_pass "Python $py_version found"

        if [ "$major" -lt 3 ] || ([ "$major" -eq 3 ] && [ "$minor" -lt 8 ]); then
            log_warn "Python version may be too old"
            suggest_fix "Old Python version" "Upgrade to Python 3.8+"
        fi
    else
        log_fail "Python 3 not installed"
        suggest_fix "Missing Python 3" "Install: sudo apt install python3 python3-pip"
    fi

    # Critical Python packages
    log_test "Checking critical Python packages..."

    local packages=("binwalk" "capstone" "yara" "pyelftools" "pwntools")
    for pkg in "${packages[@]}"; do
        if python3 -c "import $pkg" 2>/dev/null; then
            local version=$(python3 -c "import $pkg; print($pkg.__version__)" 2>/dev/null || echo "unknown")
            log_pass "$pkg Python package available ($version)"
        else
            log_fail "$pkg Python package not installed"
            suggest_fix "Missing $pkg package" "Install: pip3 install $pkg"
        fi
    done
}

# Test 5: Check binary analysis tools
test_binary_analysis_tools() {
    log_header "Testing Binary Analysis Tools"

    # readelf
    log_test "Checking readelf..."
    if command -v readelf &> /dev/null; then
        log_pass "readelf available"
    else
        log_fail "readelf not installed"
        suggest_fix "Missing readelf" "Install: sudo apt install binutils"
    fi

    # objdump
    log_test "Checking objdump..."
    if command -v objdump &> /dev/null; then
        log_pass "objdump available"
    else
        log_fail "objdump not installed"
        suggest_fix "Missing objdump" "Install: sudo apt install binutils"
    fi

    # strings
    log_test "Checking strings..."
    if command -v strings &> /dev/null; then
        local version=$(strings --version | head -1)
        log_pass "strings available: $version"
    else
        log_fail "strings not installed"
        suggest_fix "Missing strings" "Install: sudo apt install binutils"
    fi

    # file command
    log_test "Checking file command..."
    if command -v file &> /dev/null; then
        local version=$(file --version | head -1)
        log_pass "file command available: $version"
    else
        log_fail "file command not installed"
        suggest_fix "Missing file command" "Install: sudo apt install file"
    fi
}

# Test 6: Check network analysis tools
test_network_tools() {
    log_header "Testing Network Analysis Tools"

    # curl
    log_test "Checking curl..."
    if command -v curl &> /dev/null; then
        local version=$(curl --version | head -1)
        log_pass "curl available: $version"
    else
        log_warn "curl not installed (optional)"
    fi

    # wget
    log_test "Checking wget..."
    if command -v wget &> /dev/null; then
        local version=$(wget --version | head -1)
        log_pass "wget available: $version"
    else
        log_warn "wget not installed (optional)"
    fi
}

# Test 7: Check disk space and permissions
test_system_resources() {
    log_header "Testing System Resources"

    # Disk space
    log_test "Checking disk space..."
    local available_space=$(df . | tail -1 | awk '{print $4}')
    local available_gb=$((available_space / 1024 / 1024))

    if [ "$available_gb" -gt 10 ]; then
        log_pass "Sufficient disk space: ${available_gb}GB available"
    else
        log_warn "Low disk space: ${available_gb}GB available"
        suggest_fix "Low disk space" "Free up space or add storage for firmware analysis"
    fi

    # Write permissions
    log_test "Checking write permissions..."
    if [ -w "." ]; then
        log_pass "Current directory is writable"
    else
        log_fail "Current directory is not writable"
        suggest_fix "Permission denied" "Check directory permissions or work in different location"
    fi

    # /tmp permissions
    log_test "Checking /tmp permissions..."
    if [ -w "/tmp" ]; then
        log_pass "/tmp directory is writable"
    else
        log_warn "/tmp directory is not writable"
        suggest_fix "/tmp permissions" "Some tools may fail without /tmp write access"
    fi
}

# Generate summary report
generate_summary() {
    log_header "Verification Summary"

    echo -e "Total Checks: $TOTAL_CHECKS"
    echo -e "${GREEN}Passed: $PASSED_CHECKS${NC}"
    echo -e "${YELLOW}Warnings: $WARNED_CHECKS${NC}"
    echo -e "${RED}Failed: $FAILED_CHECKS${NC}"
    echo ""

    # Calculate success rate
    if [ $TOTAL_CHECKS -gt 0 ]; then
        local success_rate=$((PASSED_CHECKS * 100 / TOTAL_CHECKS))
        echo "Success Rate: ${success_rate}%"
    fi

    # Overall assessment
    echo ""
    if [ $FAILED_CHECKS -eq 0 ] && [ $WARNED_CHECKS -eq 0 ]; then
        log_pass "All tools are properly configured!"
        return 0
    elif [ $FAILED_CHECKS -eq 0 ]; then
        log_warn "All critical tools are working, but some optional tools have issues"
        return 0
    else
        log_fail "Some critical tools are missing or broken"
        return 1
    fi
}

# Auto-fix function
auto_fix() {
    log_header "Attempting Automatic Fixes"

    local fixes_applied=0

    # Fix 1: Update capstone
    if ! binwalk --help &> /dev/null 2>&1; then
        log_info "Fixing binwalk capstone compatibility..."
        pip3 install --upgrade capstone binwalk && ((fixes_applied++))
    fi

    # Fix 2: Install missing Python packages
    local missing_packages=()
    for pkg in "binwalk" "capstone" "yara" "pyelftools"; do
        if ! python3 -c "import $pkg" 2>/dev/null; then
            missing_packages+=("$pkg")
        fi
    done

    if [ ${#missing_packages[@]} -gt 0 ]; then
        log_info "Installing missing Python packages: ${missing_packages[*]}"
        pip3 install "${missing_packages[@]}" && ((fixes_applied++))
    fi

    # Fix 3: Install pwntools for checksec
    if ! command -v pwn &> /dev/null; then
        log_info "Installing pwntools for checksec..."
        pip3 install pwntools && ((fixes_applied++))
    fi

    if [ $fixes_applied -gt 0 ]; then
        log_pass "Applied $fixes_applied automatic fixes"
        log_info "Please run this script again to verify fixes"
    else
        log_info "No automatic fixes applicable"
    fi
}

# Main function
main() {
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║   IoT Firmware Analysis Tools Verification               ║"
    echo "║   Bug Detection and Automatic Fixes                      ║"
    echo "╚════════════════════════════════════════════════════════════╝"

    # Parse command line arguments
    local auto_fix_mode=false
    while [[ $# -gt 0 ]]; do
        case $1 in
            --fix)
                auto_fix_mode=true
                shift
                ;;
            --help)
                echo "Usage: $0 [--fix]"
                echo ""
                echo "Options:"
                echo "  --fix    Attempt automatic fixes for detected issues"
                echo "  --help   Show this help message"
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                echo "Use --help for usage information"
                exit 1
                ;;
        esac
    done

    # Run all tests
    test_binwalk_capstone
    test_checksec
    test_extraction_tools
    test_python_environment
    test_binary_analysis_tools
    test_network_tools
    test_system_resources

    # Generate summary
    generate_summary
    local summary_result=$?

    # Auto-fix if requested
    if [ "$auto_fix_mode" = true ] && [ $FAILED_CHECKS -gt 0 ]; then
        auto_fix
    fi

    exit $summary_result
}

# Run main function
main "$@"
