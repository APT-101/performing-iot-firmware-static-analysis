#!/usr/bin/env python3
"""
Credential and sensitive data harvester for firmware analysis
Searches for hardcoded credentials, API keys, certificates, and other sensitive data
"""

import os
import re
import sys
import hashlib
import json
from pathlib import Path
from datetime import datetime

class CredentialHarvester:
    def __init__(self, root_dir):
        self.root_dir = Path(root_dir)
        self.findings = []

    def search_patterns(self):
        """Define regex patterns for sensitive data"""
        patterns = {
            'passwords': [
                r'password\s*[:=]\s*[\'"]?[\w]+',
                r'passwd\s*[:=]\s*[\'"]?[\w]+',
                r'secret\s*[:=]\s*[\'"]?[\w]+',
                r'pwd\s*[:=]\s*[\'"]?[\w]+',
            ],
            'api_keys': [
                r'api[_-]?key\s*[:=]\s*[\'"]?[a-zA-Z0-9]{20,}',
                r'apikey\s*[:=]\s*[\'"]?[a-zA-Z0-9]{20,}',
                r'access[_-]?token\s*[:=]\s*[\'"]?[a-zA-Z0-9]{20,}',
                r'secret[_-]?key\s*[:=]\s*[\'"]?[a-zA-Z0-9]{20,}',
            ],
            'aws_keys': [
                r'AKIA[0-9A-Z]{16}',  # AWS Access Key ID
                r'[0-9a-zA-Z/+]{40}',  # AWS Secret Access Key pattern
            ],
            'database_strings': [
                r'mysql://[\w\-:]+:[\w\-]+@[\w\-.:/]+',
                r'postgresql://[\w\-:]+:[\w\-]+@[\w\-.:/]+',
                r'mongodb://[\w\-:]+:[\w\-]+@[\w\-.:/]+',
                r'redis://[\w\-:]+:[\w\-]+@[\w\-.:/]+',
            ],
            'ssh_keys': [
                r'-----BEGIN RSA PRIVATE KEY-----',
                r'-----BEGIN DSA PRIVATE KEY-----',
                r'-----BEGIN EC PRIVATE KEY-----',
                r'-----BEGIN OPENSSH PRIVATE KEY-----',
                r'ssh-rsa\s+[A-Za-z0-9+/]+[=]{0,2}\s+\S+',
            ],
            'certificates': [
                r'-----BEGIN CERTIFICATE-----',
            ],
            'jwt_tokens': [
                r'eyJ[a-zA-Z0-9_-]*\.[a-zA-Z0-9_-]*\.[a-zA-Z0-9_-]*',
            ]
        }
        return patterns

    def search_file(self, file_path, patterns):
        """Search a single file for patterns"""
        try:
            with open(file_path, 'r', errors='ignore') as f:
                content = f.read()
                findings_in_file = []

                for category, pattern_list in patterns.items():
                    for pattern in pattern_list:
                        matches = re.finditer(pattern, content, re.IGNORECASE)
                        for match in matches:
                            # Get context around the match
                            start = max(0, match.start() - 50)
                            end = min(len(content), match.end() + 50)
                            context = content[start:end].replace('\n', ' ').strip()

                            findings_in_file.append({
                                'category': category,
                                'match': match.group(),
                                'context': context,
                                'line': content[:match.start()].count('\n') + 1
                            })

                return findings_in_file
        except Exception as e:
            return []

    def harvest(self):
        """Main harvesting method"""
        print(f"[*] Starting credential harvest in: {self.root_dir}")
        patterns = self.search_patterns()

        # Common file types to search
        extensions = ['.conf', '.config', '.cfg', '.ini', '.json', '.xml',
                     '.sh', '.php', '.cgi', '.py', '.pl', '.txt', '.key',
                     '.pem', '.crt', '.db', '.sqlite']

        files_searched = 0
        for root, dirs, files in os.walk(self.root_dir):
            # Skip binary directories
            dirs[:] = [d for d in dirs if d not in ['proc', 'sys', 'dev']]

            for file in files:
                file_path = Path(root) / file

                # Check by extension or common config filenames
                if (file_path.suffix in extensions or
                    file in ['shadow', 'passwd', 'authorized_keys', 'id_rsa',
                           'known_hosts', '.htpasswd', 'web.config', 'httpd.conf']):

                    findings = self.search_file(file_path, patterns)
                    if findings:
                        for finding in findings:
                            self.findings.append({
                                'file': str(file_path.relative_to(self.root_dir)),
                                **finding
                            })
                            print(f"[!] Found {finding['category']} in {file_path.relative_to(self.root_dir)}")

                    files_searched += 1

        print(f"[*] Searched {files_searched} files")
        print(f"[*] Total findings: {len(self.findings)}")
        return self.findings

    def generate_report(self, output_file):
        """Generate a detailed report"""
        report = {
            'scan_date': datetime.now().isoformat(),
            'target_directory': str(self.root_dir),
            'total_findings': len(self.findings),
            'findings_by_category': {},
            'findings': self.findings
        }

        # Group findings by category
        for finding in self.findings:
            category = finding['category']
            if category not in report['findings_by_category']:
                report['findings_by_category'][category] = 0
            report['findings_by_category'][category] += 1

        # Write JSON report
        with open(output_file, 'w') as f:
            json.dump(report, f, indent=2)

        # Write human-readable report
        txt_file = output_file.replace('.json', '.txt')
        with open(txt_file, 'w') as f:
            f.write(f"CREDENTIAL HARVEST REPORT\n")
            f.write(f"="*60 + "\n")
            f.write(f"Date: {report['scan_date']}\n")
            f.write(f"Target: {report['target_directory']}\n")
            f.write(f"Total Findings: {report['total_findings']}\n\n")

            f.write(f"FINDINGS BY CATEGORY:\n")
            f.write("-"*60 + "\n")
            for category, count in report['findings_by_category'].items():
                f.write(f"{category}: {count}\n")

            f.write(f"\nDETAILED FINDINGS:\n")
            f.write("-"*60 + "\n")
            for i, finding in enumerate(self.findings, 1):
                f.write(f"\n{i}. {finding['category']}\n")
                f.write(f"   File: {finding['file']}\n")
                f.write(f"   Line: {finding['line']}\n")
                f.write(f"   Match: {finding['match']}\n")
                f.write(f"   Context: ...{finding['context']}...\n")

        print(f"[*] Reports saved to {output_file} and {txt_file}")

def main():
    if len(sys.argv) != 2:
        print("Usage: python3 credential_harvester.py <firmware_root_directory>")
        sys.exit(1)

    root_dir = sys.argv[1]
    if not os.path.isdir(root_dir):
        print(f"Error: {root_dir} is not a directory")
        sys.exit(1)

    harvester = CredentialHarvester(root_dir)
    findings = harvester.harvest()

    # Generate reports
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    output_dir = "credential_reports"
    os.makedirs(output_dir, exist_ok=True)

    report_file = f"{output_dir}/credentials_{timestamp}.json"
    harvester.generate_report(report_file)

if __name__ == "__main__":
    main()
