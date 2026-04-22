#!/bin/bash
# Enhanced IoT Firmware Analysis Tools Installation Script
# This script installs and verifies all required tools for firmware analysis
# Includes bug fixes for common compatibility issues

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Tool version requirements
BINWALK_MIN_VERSION="2.4.0"
CAPSTONE_REQUIRED_VERSION="4.0.0"
PYTHON_MIN_VERSION="3.8"

# Detect OS
detect_os() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS=$ID
        OS_VERSION=$VERSION_ID
    elif [ -f /etc/debian_version ]; then
        OS=debian
    elif [ -f /etc/arch-release ]; then
        OS=arch
    elif [ -f /etc/redhat-release ]; then
        OS=rhel
    else
        OS=unknown
    fi

    log_info "Detected OS: $OS"
}

# Check Python version
check_python() {
    log_info "Checking Python version..."

    if command -v python3 &> /dev/null; then
        PYTHON_VERSION=$(python3 --version | awk '{print $2}')
        PYTHON_MAJOR=$(echo $PYTHON_VERSION | cut -d. -f1)
        PYTHON_MINOR=$(echo $PYTHON_VERSION | cut -d. -f2)

        log_info "Found Python $PYTHON_VERSION"

        if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 8 ]); then
            log_error "Python $PYTHON_MIN_VERSION or higher required"
            return 1
        fi

        log_success "Python version check passed"
        return 0
    else
        log_error "Python 3 not found"
        return 1
    fi
}

# Install system packages
install_system_packages() {
    log_info "Installing system packages..."

    case $OS in
        ubuntu|debian)
            log_info "Installing packages for Ubuntu/Debian..."
            sudo apt update
            sudo apt install -y \
                binwalk \
                squashfs-tools \
                ubireader \
                jffs2reader \
                yara \
                checksec \
                python3 \
                python3-pip \
                python3-dev \
                git \
                wget \
                curl \
                file \
                hexdump \
                xz-utils \
                lzma \
                bzip2 \
                p7zip-full \
                liblzma-dev \
                liblzo2-dev \
                zlib1g-dev \
                libssl-dev \
                libcapstone-dev \
                capstone-tool \
                python3-capstone || log_warning "Some packages failed to install"
            ;;

        arch|manjaro)
            log_info "Installing packages for Arch Linux..."
            sudo pacman -S --needed \
                binwalk \
                squashfs-tools \
                yara \
                python \
                python-pip \
                git \
                wget \
                curl \
                file \
                hexdump \
                xz \
                lzo \
                openssl \
                capstone \
                python-capstone || log_warning "Some packages failed to install"
            ;;

        fedora|rhel|centos)
            log_info "Installing packages for Fedora/RHEL..."
            sudo dnf install -y \
                binwalk \
                squashfs-tools \
                yara \
                python3 \
                python3-pip \
                git \
                wget \
                curl \
                file \
                hexdump \
                xz \
                lzo \
                openssl \
                capstone \
                python3-capstone || log_warning "Some packages failed to install"
            ;;

        *)
            log_warning "Unknown OS $OS, attempting generic installation..."
            ;;
    esac

    log_success "System packages installation completed"
}

# Fix binwalk capstone compatibility issue
fix_binwalk_capstone() {
    log_info "Fixing binwalk capstone compatibility issue..."

    # Check if binwalk has the capstone issue
    if command -v binwalk &> /dev/null; then
        # Test binwalk for the AttributeError
        if binwalk --help &> /dev/null; then
            log_info "Binwalk appears to be working correctly"
        else
            log_warning "Binwalk has compatibility issues, attempting to fix..."

            # Try to fix by updating capstone
            log_info "Updating capstone Python package..."
            pip3 install --upgrade capstone

            # If that doesn't work, reinstall binwalk from pip
            if ! binwalk --help &> /dev/null; then
                log_info "Reinstalling binwalk from pip..."
                pip3 uninstall -y binwalk
                pip3 install binwalk --upgrade
            fi
        fi
    else
        log_warning "Binwalk not found, will install from pip"
        pip3 install binwalk --upgrade
    fi

    log_success "Binwalk capstone compatibility check completed"
}

# Install Python tools
install_python_tools() {
    log_info "Installing Python-based tools..."

    # Core Python packages
    log_info "Installing core Python packages..."
    pip3 install --upgrade \
        binwalk \
        capstone \
        yara-python \
        pyelftools \
        cryptography \
        requests \
        beautifulsoup4 \
        lxml \
        pyyaml \
        tqdm || log_warning "Some Python packages failed to install"

    # Optional but recommended packages
    log_info "Installing optional Python packages..."
    pip3 install --upgrade \
        pwntools \
        angr \
        unicorn \
        keystone-engine \
        flirts || log_warning "Some optional packages failed to install"

    log_success "Python tools installation completed"
}

# Install checksec properly
install_checksec() {
    log_info "Installing checksec..."

    # Method 1: System package
    if command -v checksec &> /dev/null; then
        log_info "Checksec already installed via system package"
        return 0
    fi

    # Method 2: pwntools (recommended)
    if command -v pwn &> /dev/null; then
        log_info "Checksec available via pwntools"
        return 0
    fi

    # Method 3: Install from GitHub
    log_info "Installing checksec from GitHub..."
    cd /tmp
    git clone https://github.com/slimm609/checksec.sh.git
    cd checksec.sh
    sudo cp checksec /usr/local/bin/
    sudo chmod +x /usr/local/bin/checksec
    cd -
    rm -rf /tmp/checksec.sh

    log_success "Checksec installation completed"
}

# Install firmware-specific tools
install_firmware_tools() {
    log_info "Installing firmware analysis tools..."

    # Install ubi_reader if not available
    if ! command -v ubireader &> /dev/null; then
        log_info "Installing ubi_reader..."
        pip3 install ubi-reader
    fi

    # Install firmware analysis toolkit
    log_info "Installing additional firmware tools..."
    pip3 install --upgrade \
        fat \
        prevision \
        rsa \
        pyasn1 \
        cve-bin-tool || log_warning "Some firmware tools failed to install"

    log_success "Firmware tools installation completed"
}

# Verify tool installations
verify_tools() {
    log_info "Verifying tool installations..."

    local tools_ok=0
    local tools_failed=0

    # Core tools to check
    declare -A core_tools=(
        ["binwalk"]="binwalk"
        ["file"]="file"
        ["strings"]="strings"
        ["grep"]="grep"
        ["dd"]="dd"
        ["hexdump"]="hexdump"
        ["unsquashfs"]="unsquashfs"
    )

    # Python tools to check
    declare -A python_tools=(
        ["checksec"]="pwn checksec"
        ["python3"]="python3"
        ["cve-bin-tool"]="cve-bin-tool"
    )

    # Check core tools
    for tool in "${!core_tools[@]}"; do
        if command -v "$tool" &> /dev/null; then
            log_success "$tool: OK"
            ((tools_ok++))
        else
            log_error "$tool: FAILED"
            ((tools_failed++))
        fi
    done

    # Check Python tools
    for tool in "${!python_tools[@]}"; do
        cmd="${python_tools[$tool]}"
        if $cmd --help &> /dev/null || $cmd -h &> /dev/null || $cmd --version &> /dev/null; then
            log_success "$tool: OK"
            ((tools_ok++))
        else
            log_error "$tool: FAILED"
            ((tools_failed++))
        fi
    done

    # Special checks
    log_info "Running special compatibility checks..."

    # Check binwalk functionality
    if command -v binwalk &> /dev/null; then
        if binwalk --help &> /dev/null; then
            log_success "binwalk functionality: OK"
        else
            log_error "binwalk functionality: FAILED (capstone issue)"
            ((tools_failed++))
        fi
    fi

    # Check pwntools checksec
    if command -v pwn &> /dev/null; then
        if pwn checksec --help &> /dev/null; then
            log_success "pwntools checksec: OK"
        else
            log_warning "pwntools checksec: FAILED (may need manual configuration)"
        fi
    fi

    log_info "Tool verification completed: $tools_ok OK, $tools_failed FAILED"

    return $tools_failed
}

# Create tool compatibility wrapper
create_wrapper_scripts() {
    log_info "Creating tool compatibility wrappers..."

    local wrapper_dir="$HOME/.local/bin"
    mkdir -p "$wrapper_dir"

    # Create checksec wrapper
    cat > "$wrapper_dir/checksec" << 'EOF'
#!/bin/bash
# Checksec compatibility wrapper

# Method 1: Try pwntools checksec
if command -v pwn &> /dev/null; then
    if pwn checksec "$@" 2>/dev/null; then
        exit 0
    fi
fi

# Method 2: Try system checksec
if command -v checksec.real &> /dev/null; then
    checksec.real "$@"
    exit $?
fi

# Method 3: Try local checksec
if [ -f "/usr/local/bin/checksec" ]; then
    /usr/local/bin/checksec "$@"
    exit $?
fi

echo "Error: checksec not found. Please install pwntools or checksec.sh"
exit 1
EOF

    chmod +x "$wrapper_dir/checksec"
    log_success "Created checksec wrapper"

    # Create binwalk wrapper
    cat > "$wrapper_dir/binwalk" << 'EOF'
#!/bin/bash
# Binwalk compatibility wrapper with capstone fix

# Set environment variable to disable problematic modules
export BINWALK_DISABLE_CAPSTONE_DISASM=1

# Call real binwalk
if command -v binwalk.real &> /dev/null; then
    binwalk.real "$@"
    exit $?
fi

# Try system binwalk
if [ -f "/usr/bin/binwalk" ]; then
    /usr/bin/binwalk "$@"
    exit $?
fi

echo "Error: binwalk not found"
exit 1
EOF

    chmod +x "$wrapper_dir/binwalk"
    log_success "Created binwalk wrapper"

    # Add wrapper directory to PATH if not already present
    if [[ ":$PATH:" != *":$wrapper_dir:"* ]]; then
        echo "export PATH=\"$wrapper_dir:\$PATH\"" >> ~/.bashrc
        log_info "Added $wrapper_dir to PATH in ~/.bashrc"
        log_warning "Please run 'source ~/.bashrc' or restart your shell"
    fi

    log_success "Tool compatibility wrappers created"
}

# Generate installation report
generate_report() {
    log_info "Generating installation report..."

    local report_file="$HOME/firmware_tools_installation_report.txt"

    cat > "$report_file" << EOF
IoT Firmware Analysis Tools Installation Report
==============================================
Date: $(date)
OS: $OS $OS_VERSION
User: $USER

Installed Tools:
--------------
EOF

    # Add tool versions
    {
        echo "binwalk: $(binwalk --help 2>&1 | head -1 || echo 'Not installed')"
        echo "file: $(file --version | head -1)"
        echo "strings: $(strings --version | head -1)"
        echo "grep: $(grep --version | head -1)"
        echo "python3: $(python3 --version)"
        echo "pip3: $(pip3 --version)"

        if command -v pwn &> /dev/null; then
            echo "pwntools: $(pwn --version 2>&1 || echo 'Installed')"
        fi

        echo ""
        echo "Python Packages:"
        pip3 list | grep -E "binwalk|capstone|yara|pyelftools|pwntools"

    } >> "$report_file"

    log_success "Installation report saved to $report_file"
}

# Main installation flow
main() {
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║   IoT Firmware Analysis Tools Installation                ║"
    echo "║   Enhanced Version with Bug Fixes                         ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""

    # Detect OS
    detect_os

    # Check prerequisites
    log_info "Checking prerequisites..."
    check_python || {
        log_error "Python prerequisite check failed"
        exit 1
    }

    # Install tools
    install_system_packages
    fix_binwalk_capstone
    install_python_tools
    install_checksec
    install_firmware_tools

    # Create compatibility wrappers
    create_wrapper_scripts

    # Verify installations
    verify_tools

    # Generate report
    generate_report

    echo ""
    log_success "Installation completed!"
    echo ""
    log_info "Next steps:"
    echo "1. Run: source ~/.bashrc (or restart your terminal)"
    echo "2. Test tools: ./quick_scan.sh test_firmware.bin"
    echo "3. Check report: cat $report_file"
    echo ""
}

# Run main function
main "$@"
