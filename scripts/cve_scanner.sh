#!/bin/bash
# CVE Scanner for IoT Firmware Analysis
# Integrates cve-bin-tool for automated CVE vulnerability scanning
# Part of the IoT Firmware Static Analysis skill

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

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

log_section() {
    echo -e "${PURPLE}[+] $1${NC}"
}

# Check if cve-bin-tool is installed
check_cve_bin_tool() {
    log_info "Checking cve-bin-tool installation..."

    if command -v cve-bin-tool &> /dev/null; then
        local version=$(cve-bin-tool --version 2>&1 | head -1)
        log_success "cve-bin-tool found: $version"
        return 0
    else
        log_warning "cve-bin-tool not found"
        return 1
    fi
}

# Install cve-bin-tool
install_cve_bin_tool() {
    log_info "Installing cve-bin-tool..."

    # Try pip3 first
    if command -v pip3 &> /dev/null; then
        log_info "Installing via pip3..."
        pip3 install cve-bin-tool --upgrade

        if check_cve_bin_tool; then
            log_success "cve-bin-tool installed successfully"
            return 0
        fi
    fi

    log_error "Failed to install cve-bin-tool"
    log_info "Please install manually:"
    log_info "  pip3 install cve-bin-tool"
    return 1
}

# Update CVE database
update_cve_db() {
    log_section "Updating CVE Database"
    log_info "This may take a while on first run..."

    if cve-bin-tool -u 2>&1 | grep -q "Update complete\|Successfully"; then
        log_success "CVE database updated successfully"
        return 0
    else
        log_warning "CVE database update may have failed"
        log_warning "You may need to run: cve-bin-tool -u"
        return 1
    fi
}

# Scan extracted firmware
scan_firmware() {
    local target_dir="$1"
    local output_format="${2:-json}"
    local output_dir="${3:-cve_reports}"

    if [ ! -d "$target_dir" ]; then
        log_error "Target directory not found: $target_dir"
        return 1
    fi

    # Create output directory
    mkdir -p "$output_dir"

    # Generate timestamp for reports
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local report_prefix="$output_dir/cve_scan_$timestamp"

    log_section "Scanning for CVE Vulnerabilities"
    log_info "Target directory: $target_dir"
    log_info "Output format: $output_format"
    log_info "Report prefix: $report_prefix"

    # Build cve-bin-tool command
    local cmd="cve-bin-tool"

    # Add options
    cmd="$cmd -s"  # Skip obviously non-executable files
    cmd="$cmd --output-format $output_format"

    # Determine output file based on format
    case "$output_format" in
        json)
            cmd="$cmd --output $report_prefix.json"
            ;;
        csv)
            cmd="$cmd --output $report_prefix.csv"
            ;;
        html)
            cmd="$cmd --output $report_prefix.html"
            ;;
        console)
            # No output file needed for console
            ;;
        *)
            log_warning "Unknown format: $output_format, using JSON"
            cmd="$cmd --output $report_prefix.json"
            ;;
    esac

    # Add target directory
    cmd="$cmd $target_dir"

    log_info "Running: $cmd"

    # Run the scan
    if eval "$cmd"; then
        log_success "CVE scan completed successfully"

        # Display summary
        if [ -f "${report_prefix}.json" ]; then
            display_json_summary "${report_prefix}.json"
        elif [ -f "${report_prefix}.csv" ]; then
            display_csv_summary "${report_prefix}.csv"
        fi

        return 0
    else
        log_error "CVE scan failed"
        return 1
    fi
}

# Display summary from JSON report
display_json_summary() {
    local json_file="$1"

    log_section "CVE Scan Summary"

    if ! command -v jq &> /dev/null; then
        log_warning "jq not found. Install jq for detailed summary: apt install jq"
        log_info "JSON report saved to: $json_file"
        return 0
    fi

    # Parse JSON and display summary
    local total_vulns=$(jq '[.results | .[] | .vulnerabilities | length] | add' "$json_file" 2>/dev/null || echo "N/A")
    local affected_files=$(jq '.results | length' "$json_file" 2>/dev/null || echo "N/A")

    log_info "Affected Files: $affected_files"
    log_info "Total Vulnerabilities: $total_vulns"

    # Show critical vulnerabilities
    log_section "Critical Vulnerabilities (CVSS >= 9.0)"
    jq -r '.results[] |
        select(.vulnerabilities != null) |
        .vulnerabilities[] |
        select(.cvss >= 9.0) |
        "\(.cvss) | \(.cve_id) | \(.description)"' "$json_file" 2>/dev/null | head -10 || log_warning "No critical vulnerabilities found or jq parsing failed"

    # Show top affected components
    log_section "Top Affected Components"
    jq -r '.results[] |
        "\(.filename): \(.vulnerabilities | length) vulnerabilities"' "$json_file" 2>/dev/null | sort -t':' -k2 -nr | head -5 || log_warning "Could not extract component summary"

    log_info "Full report: $json_file"
}

# Display summary from CSV report
display_csv_summary() {
    local csv_file="$1"

    log_section "CVE Scan Summary"

    # Count lines (excluding header)
    local vuln_count=$(tail -n +2 "$csv_file" | wc -l)

    log_info "Total Vulnerabilities: $vuln_count"
    log_info "Full report: $csv_file"
}

# Generate Chinese report (compatible with skill requirements)
generate_chinese_report() {
    local report_prefix="$1"
    local target_dir="$2"

    local report_file="${report_prefix}_chinese.txt"

    log_section "生成中文漏洞报告"

    cat > "$report_file" << EOF
# IoT 固件 CVE 漏洞扫描报告

## 扫描信息
- **扫描时间**: $(date '+%Y-%m-%d %H:%M:%S')
- **目标目录**: $target_dir
- **扫描工具**: cve-bin-tool $(cve-bin-tool --version 2>&1 | head -1)
- **扫描模式**: 静态二进制分析

## 漏洞统计

### 严重性分布
EOF

    if [ -f "${report_prefix}.json" ] && command -v jq &> /dev/null; then
        # Parse JSON and generate Chinese report
        jq -r '.results[] |
            select(.vulnerabilities != null) |
            .vulnerabilities[] |
            "- **\(.cve_id)**: CVSS \(.cvss) - \(.description // "无描述")"' "${report_prefix}.json" >> "$report_file"
    fi

    log_success "中文报告已生成: $report_file"
}

# Multi-format scan (generate all formats)
scan_all_formats() {
    local target_dir="$1"
    local output_dir="${2:-cve_reports}"

    log_section "Multi-Format CVE Scan"

    for format in json csv html; do
        log_info "Scanning with format: $format"
        scan_firmware "$target_dir" "$format" "$output_dir"
        echo
    done
}

# Export results for skill integration
export_for_skill() {
    local report_prefix="$1"
    local output_dir="${2:-cve_reports}"

    log_section "导出技能集成数据"

    local export_file="$output_dir/skill_integration.json"

    if [ -f "${report_prefix}.json" ] && command -v jq &> /dev/null; then
        # Extract relevant data for skill integration
        jq '{
            "scan_time": now | todate,
            "total_vulnerabilities": [.results[].vulnerabilities | length] | add,
            "affected_files": [.results | length],
            "critical_vulnerabilities": [.results[].vulnerabilities[] | select(.cvss >= 9.0)],
            "high_vulnerabilities": [.results[].vulnerabilities[] | select(.cvss >= 7.0 and .cvss < 9.0)],
            "components": [.results[] | {
                "file": .filename,
                "vendor": .vendor,
                "product": .product,
                "version": .version,
                "vulnerability_count": (.vulnerabilities | length)
            }]
        }' "${report_prefix}.json" > "$export_file"

        log_success "技能集成数据已导出: $export_file"
    else
        log_warning "无法导出技能集成数据 (需要 jq 和 JSON 报告)"
    fi
}

# Display usage
usage() {
    cat << EOF
CVE Scanner for IoT Firmware Analysis
用法: $0 [选项] <目标目录>

选项:
    -i, --install          安装 cve-bin-tool
    -u, --update           更新 CVE 数据库
    -s, --scan             扫描固件 (默认)
    -a, --all-formats      生成所有格式报告 (JSON/CSV/HTML)
    -f, --format FORMAT    输出格式 (json|csv|html|console)
    -o, --output DIR       输出目录 (默认: cve_reports)
    -r, --report PREFIX    生成中文报告
    -e, --export           导出技能集成数据
    -h, --help             显示此帮助信息

示例:
    # 安装 cve-bin-tool
    $0 --install

    # 更新 CVE 数据库
    $0 --update

    # 扫描提取的固件
    $0 --scan extracted_firmware/

    # 生成所有格式报告
    $0 --all-formats extracted_firmware/

    # 指定输出格式和目录
    $0 --scan --format json --output reports/ extracted_firmware/

    # 生成中文报告
    $0 --scan --report cve_reports/cve_scan_20240120 extracted_firmware/

    # 完整工作流程
    $0 --update && $0 --all-formats extracted_firmware/

EOF
}

# Main script logic
main() {
    local target_dir=""
    local output_format="json"
    local output_dir="cve_reports"
    local install_mode=false
    local update_mode=false
    local all_formats=false
    local generate_report=false
    local export_data=false

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -i|--install)
                install_mode=true
                shift
                ;;
            -u|--update)
                update_mode=true
                shift
                ;;
            -s|--scan)
                shift
                ;;
            -a|--all-formats)
                all_formats=true
                shift
                ;;
            -f|--format)
                output_format="$2"
                shift 2
                ;;
            -o|--output)
                output_dir="$2"
                shift 2
                ;;
            -r|--report)
                generate_report=true
                shift
                ;;
            -e|--export)
                export_data=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            -*)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
            *)
                target_dir="$1"
                shift
                ;;
        esac
    done

    # Install mode
    if [ "$install_mode" = true ]; then
        if check_cve_bin_tool; then
            log_info "cve-bin-tool already installed"
        else
            install_cve_bin_tool || exit 1
        fi
        exit 0
    fi

    # Check tool installation
    if ! check_cve_bin_tool; then
        log_error "cve-bin-tool not found. Run with --install to install."
        exit 1
    fi

    # Update mode
    if [ "$update_mode" = true ]; then
        update_cve_db
        exit 0
    fi

    # Scan mode
    if [ -z "$target_dir" ]; then
        log_error "Please specify target directory"
        usage
        exit 1
    fi

    # Perform scan
    if [ "$all_formats" = true ]; then
        scan_all_formats "$target_dir" "$output_dir"

        # Find the latest JSON report for additional processing
        local latest_json=$(ls -t "$output_dir"/cve_scan_*_json.json 2>/dev/null | head -1)
        if [ -n "$latest_json" ]; then
            local report_prefix="${latest_json%_json.json}"

            if [ "$generate_report" = true ]; then
                generate_chinese_report "$report_prefix" "$target_dir"
            fi

            if [ "$export_data" = true ]; then
                export_for_skill "$report_prefix" "$output_dir"
            fi
        fi
    else
        scan_firmware "$target_dir" "$output_format" "$output_dir"

        # Get the report prefix for additional processing
        local report_prefix="$output_dir/cve_scan_$(date +%Y%m%d_%H%M%S)"

        if [ "$generate_report" = true ]; then
            generate_chinese_report "$report_prefix" "$target_dir"
        fi

        if [ "$export_data" = true ]; then
            export_for_skill "$report_prefix" "$output_dir"
        fi
    fi
}

# Run main function
main "$@"
