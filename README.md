# IoT 固件静态安全分析技能包

[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-2.1.0-green.svg)](SKILL.md)
[![Domain](https://img.shields.io/badge/domain-cybersecurity-red.svg)](SKILL.md)
[![Subdomain](https://img.shields.io/badge/subdomain-firmware%20analysis-orange.svg)](SKILL.md)

## 📖 概述

`performing-iot-firmware-static-analysis` 是一个专业的 IoT 固件静态安全分析技能包，能够在**无需物理硬件或运行时执行**的情况下，对 IoT 固件镜像进行全面的安全评估。该技能包专注于离线固件安全评估，包括固件提取、文件系统分析、二进制逆向工程、凭证收集、漏洞扫描和恶意软件检测。

### 🎯 核心特性

- ✅ **零硬件依赖** - 纯静态分析，无需物理设备访问
- ✅ **全面覆盖** - 涵盖 25+ 种固件格式和文件系统类型
- ✅ **自动化工具链** - 提供完整的自动化脚本和工作流程
- ✅ **深度分析** - 支持二进制逆向、CVE 漏洞扫描、恶意软件检测
- ✅ **中文报告** - 自动生成详细的中文安全评估报告
- ✅ **Docker 支持** - 提供隔离的分析环境
- ✅ **Android IoT 支持** - 专门针对基于 Android 的 IoT 设备进行深度分析

---

## 🚀 快速开始

### 环境要求

#### 必需工具
- `binwalk` - 固件提取和签名扫描
- `squashfs-tools` - SquashFS 文件系统支持
- `yara` - 恶意软件签名匹配
- `checksec` - 二进制安全加固检查
- `python3` (>= 3.7) - 脚本执行
- `git` - 代码管理

#### 可选工具
- `Ghidra` - 逆向工程分析
- `radare2` - 二进制分析
- `cve-bin-tool` - CVE 漏洞自动扫描
- `qemu-user-static` - 用户空间 QEMU 仿真

### 安装方式

#### 方式 1：Docker 环境（推荐）

```bash
# 使用 Kali Linux Docker 容器
docker pull kalilinux/kali-rolling

# 创建持久化分析容器
docker run -it --name firmware-analysis \
    -v ~/firmware-work:/workspace \
    -v ~/firmware-tools:/tools \
    kalilinux/kali-rolling bash

# 在容器内安装工具
apt update && apt install -y \
    binwalk squashfs-tools ubireader jffs2reader \
    yara checksec python3 python3-pip git

# 安装 Python 工具
pip3 install binwalk yara-python cve-bin-tool pyelftools
```

#### 方式 2：本机安装

**Debian/Ubuntu:**
```bash
sudo apt update
sudo apt install -y binwalk squashfs-tools ubireader \
    jffs2reader yara checksec python3 python3-pip git

pip3 install binwalk yara-python cve-bin-tool
```

**Arch Linux:**
```bash
sudo pacman -S binwalk squashfs-tools yara python-pip git
pip install binwalk yara-python cve-bin-tool
```

**Fedora/RHEL:**
```bash
sudo dnf install -y binwalk squashfs-tools yara python3-pip git
pip3 install binwalk yara-python cve-bin-tool
```

#### 方式 3：自动化脚本安装

```bash
# 使用提供的安装脚本
cd scripts/
chmod +x install_tools.sh
sudo ./install_tools.sh
```

---

## 📚 功能模块

### 1. 固件提取与预处理

该模块负责解构各种格式的固件镜像，识别加密状态，提取文件系统。

#### 支持的固件格式

| 格式类型 | 扩展名 | 说明 |
|---------|--------|------|
| **原始二进制** | `.bin`, `.img`, `.trx` | 未格式化的原始固件镜像 |
| **ELF 可执行文件** | `.elf` | ELF 格式的引导加载程序/固件 |
| **压缩档案** | `.tar`, `.gz`, `.bz2`, `.xz`, `.lzma`, `.7z`, `.rar`, `.zip` | 各种压缩格式 |
| **文件系统镜像** | `.squashfs`, `.jffs2`, `.ubi`, `.ubifs`, `.yaffs2`, `.cramfs` | 嵌入式文件系统 |
| **内核镜像** | `.vmlinuz`, `.zImage`, `uImage` | 压缩的 Linux 内核 |
| **厂商特定格式** | `.nuzip`, `.cap`, `.pkg`, `.apk`, `.enc`, `.rbi` | 各厂商专有格式 |

#### 核心功能

##### 1.1 熵值分析与加密识别

```bash
# 熵值分析 - 检测加密/压缩
binwalk -E firmware.bin

# 文件类型识别
file firmware.bin

# 签名扫描
binwalk firmware.bin
```

**输出示例：**
- **熵值 < 4.0**: 明文或轻度压缩
- **熵值 4.0-6.0**: 中等压缩
- **熵值 6.0-7.0**: 强压缩
- **熵值 7.0-8.0**: 加密或高强度压缩

##### 1.2 递归固件提取

```bash
# 使用自动化脚本
./scripts/extract_firmware.sh firmware.bin

# 或手动提取
binwalk -Me firmware.bin --run-as=root
```

##### 1.3 厂商特定格式处理

```bash
# .nuzip 格式处理（厂商容器）
if [[ "firmware.bin" == *.nuzip ]]; then
    unzip -l firmware.bin              # 列出内容
    unzip -o firmware.bin -d extracted/ # 提取内容
    # 分析提取的 ZIP 文件和元数据
fi
```

---

### 2. 静态文件系统审计

对提取的文件系统进行深入的安全审计，寻找敏感信息、权限问题和配置漏洞。

#### 2.1 硬编码凭证检索

```bash
# 使用自动化脚本
python3 scripts/credential_harvester.py <extracted_rootfs>

# 手动搜索
grep -rn "password\|passwd\|secret\|key\|token" extracted-root/etc/
find extracted-root/ -name "*.key" -o -name "*.pem" -o -name "*.crt"
strings -a extracted-root/* | grep -E "password\s*[:=][^'"`\s]{4,}"
```

**检测项目：**
- ✅ 密码和认证凭证
- ✅ API 密钥和访问令牌
- ✅ 数据库连接字符串
- ✅ SSH 私钥和 SSL 证书
- ✅ WiFi 凭据和网络密钥
- ✅ 云服务凭证（AWS、Azure、GCP）

#### 2.2 敏感路径与 Web 根目录扫描

```bash
# 查找 Web 根目录
find extracted-root/ -path "*/www/*" -o -path "*/web/*" -o -path "*/html/*"

# 查找管理面板
find extracted-root/ -name "*admin*" -o -name "*test*" -o -name "*debug*"

# 分析 Web 服务器配置
cat extracted-root/etc/lighttpd.conf
cat extracted-root/etc/nginx/nginx.conf
```

**检测项目：**
- ✅ 隐藏的管理界面
- ✅ 测试接口和调试端点
- ✅ 未公开的后台接口
- ✅ CGI 脚本和 Web 应用程序

#### 2.3 权限加固评估

```bash
# 使用自动化脚本
./scripts/binary_security_audit.sh <extracted_rootfs>

# 手动检查
find extracted-root/ -perm -4000 -type f  # SUID 文件
find extracted-root/ -perm -2000 -type f  # SGID 文件
find extracted-root/ -perm -o+w -type f   # 全局可写文件
```

**检测项目：**
- ✅ SUID/SGID 二进制文件
- ✅ 权限过宽的文件和目录
- ✅ 可利用的提权路径
- ✅ 危险权限组合

#### 2.4 配置文件安全性

```bash
# 服务配置审计
find extracted-root/etc/ -name "*.conf" -o -name "*.cfg" -o -name "*.ini"

# 检查不安全协议
grep -rn "telnet\|ftp" extracted-root/etc/

# SSH 配置检查
cat extracted-root/etc/ssh/sshd_config
```

**检测项目：**
- ✅ 不安全的协议配置（Telnet、FTP）
- ✅ 默认端口使用
- ✅ 认证机制问题
- ✅ 日志记录配置

---

### 3. 二进制文件安全性

对固件中的二进制文件进行深入的安全分析。

#### 3.1 编译保护机制检测

```bash
# 使用 checksec 检查二进制加固
checksec --file=extracted-root/bin/busybox

# 批量检查
./scripts/binary_security_audit.sh <extracted_rootfs>
```

**检查项目：**
| 保护机制 | 说明 | 风险等级 |
|---------|------|----------|
| **NX/DEP** | 栈不可执行 | 🔴 高 |
| **Canary** | 栈保护 | 🔴 高 |
| **PIE/ASLR** | 地址随机化 | 🟡 中 |
| **RELRO** | 重定位只读 | 🟡 中 |

#### 3.2 危险函数调用扫描

```bash
# 搜索危险函数
strings extracted-root/usr/bin/httpd | grep -E "strcpy|sprintf|gets|system"

# 自动化检测
./scripts/binary_security_audit.sh <extracted_rootfs>
```

**检测的危险函数：**
- `strcpy`, `sprintf`, `gets` - 缓冲区溢出风险
- `system`, `exec`, `popen` - 命令注入风险
- `malloc`, `free` - 内存管理问题

#### 3.3 第三方库 CVE 关联

```bash
# 使用 CVE 扫描脚本
./scripts/cve_scanner.sh --scan <extracted_rootfs>

# 生成所有格式报告
./scripts/cve_scanner.sh --all-formats <extracted_rootfs>
```

**支持的输出格式：**
- JSON - 机器可读格式
- CSV - 表格数据
- HTML - 可视化报告
- Console - 终端输出

#### 3.4 字符串与硬编码逻辑分析

```bash
# 提取字符串
strings extracted-root/usr/bin/httpd | grep -iE "password|login|admin|root"

# 搜索硬编码 IP
strings extracted-root/usr/bin/* | grep -E "192\.168\.|10\.|172\."

# 搜索硬编码 URL
strings extracted-root/usr/bin/* | grep -E "https?://|ftp://"
```

**检测项目：**
- ✅ 硬编码的网络配置（IP、域名、URL）
- ✅ 硬编码的密钥和凭证
- ✅ 加密算法使用情况
- ✅ 协议逻辑分析

---

### 4. 动态仿真与交互测试

在受控环境中对固件进行动态分析。

#### 4.1 固件环境仿真

```bash
# ARM chroot 环境设置
sudo chroot extracted-root/ /bin/sh

# QEMU 仿真
qemu-system-arm -M virt -kernel zImage \
    -drive file=rootfs.ext4,if=virtio -net nic -net user
```

#### 4.2 运行时系统调用监控

```bash
# 系统调用监控
strace -f -e trace=network,process,signal -o strace_output.txt

# 库调用监控
ltrace -f -e trace=malloc,free,strcpy -o ltrace_output.txt
```

#### 4.3 通信协议重放攻击

```bash
# 使用 Wireshark 分析
wireshark network_capture.pcap

# 使用 Burp Suite 重放
burprepeater captured_request
```

#### 4.4 端口模糊测试

```bash
# 端口扫描
nmap -sV -p- localhost

# 使用 AFL 进行模糊测试
afl-fuzz -i input_dir -o output_dir -- target_binary @@
```

---

### 5. 恶意软件特征与持久化检测

检测固件中的恶意软件和持久化机制。

#### 5.1 启动项与持久化分析

```bash
# 启动脚本分析
cat extracted-root/etc/init.d/rcS
cat extracted-root/etc/inittab

# Cron 任务分析
find extracted-root/ -name "crontab" -o -name "cron*" | xargs cat

# 后门检测
grep -rn "nc\|netcat\|ncat\|/bin/sh\|bash -i" extracted-root/etc/
```

#### 5.2 恶意代码指纹匹配

```bash
# YARA 规则扫描
yara -r /path/to/malware-rules/ extracted-root/

# 已知恶意软件家族检测
strings extracted-root/usr/bin/* | grep -E "mirai|gafgyt|tsunami"
```

#### 5.3 反分析与混淆检测

```bash
# 加壳检测
file extracted-root/usr/bin/suspicious_binary
strings extracted-root/usr/bin/suspicious_binary | head -20

# 代码混淆检测
readelf -S extracted-root/usr/bin/suspicious_binary
```

---

### 6. 更新机制安全

评估固件更新机制的安全性。

#### 6.1 固件签名校验测试

```bash
# 搜索更新脚本
find extracted-root/ -name "*update*" -o -name "*upgrade*"

# 检查签名验证
grep -rn "signature\|verify\|checksum\|hash" extracted-root/etc/
```

#### 6.2 更新传输安全性

```bash
# 传输协议分析
grep -rn "http://\|https://\|ftp://" extracted-root/etc/

# 证书验证检查
find extracted-root/ -name "*.crt" -o -name "*.pem"
```

#### 6.3 版本回滚防御测试

```bash
# 版本检查机制
find extracted-root/ -name "*version*" -o -name "*ver*"

# 回滚保护分析
grep -rn "rollback\|downgrade\|version.*check" extracted-root/etc/
```

---

## 🛠️ 自动化脚本

技能包提供了完整的自动化脚本，位于 `scripts/` 目录：

### 脚本列表

| 脚本名称 | 功能 | 使用方法 |
|---------|------|---------|
| `extract_firmware.sh` | 自动固件提取 | `./extract_firmware.sh <firmware_file>` |
| `credential_harvester.py` | 凭证收集 | `python3 credential_harvester.py <rootfs>` |
| `docker_analysis_setup.sh` | Docker 环境设置 | `./docker_analysis_setup.sh` |
| `quick_scan.sh` | 快速安全评估 | `./quick_scan.sh <firmware_file>` |
| `binary_security_audit.sh` | 二进制安全审计 | `./binary_security_audit.sh <rootfs>` |
| `cve_scanner.sh` | CVE 漏洞扫描 | `./cve_scanner.sh --scan <rootfs>` |
| `install_tools.sh` | 工具安装 | `./install_tools.sh` |
| `verify_tools.sh` | 工具验证 | `./verify_tools.sh` |

### 使用示例

#### 1. 完整分析工作流

```bash
# 步骤 1: 固件提取
./scripts/extract_firmware.sh router_firmware.bin

# 步骤 2: 凭证收集
python3 scripts/credential_harvester.py \
    _router_firmware.bin.extracted/squashfs-root

# 步骤 3: 二进制安全审计
./scripts/binary_security_audit.sh \
    _router_firmware.bin.extracted/squashfs-root

# 步骤 4: CVE 漏洞扫描
./scripts/cve_scanner.sh --scan \
    _router_firmware.bin.extracted/squashfs-root
```

#### 2. 快速安全评估

```bash
# 快速扫描
./scripts/quick_scan.sh suspicious_firmware.bin

# 查看结果
cat quick_scan_results.txt
```

#### 3. Docker 环境使用

```bash
# 设置 Docker 环境
./scripts/docker_analysis_setup.sh

# 进入容器
docker exec -it firmware-analysis bash

# 在容器内分析
cd /workspace
./scripts/quick_scan.sh firmware.bin
```

---

## 📊 报告生成

技能包会自动生成详细的中文安全评估报告，包括：

### 报告结构

```
IoT固件安全评估报告/
├── 1. 固件基本信息
│   ├── 固件元数据
│   ├── 技术规格
│   └── 分区布局
├── 2. 固件提取与预处理
│   ├── 熵值分析与加密识别
│   ├── 文件系统解构
│   └── 敏感路径与符号链接审计
├── 3. 静态文件系统审计
│   ├── 硬编码凭证检索
│   ├── 敏感路径与 Web 根目录扫描
│   ├── 权限加固评估
│   └── 配置文件安全性
├── 4. 二进制文件安全性
│   ├── 编译保护机制检测
│   ├── 危险函数调用扫描
│   ├── 第三方库 CVE 关联
│   └── 字符串与硬编码逻辑分析
├── 5. 动态仿真与交互测试
│   ├── 固件环境仿真
│   ├── 运行时系统调用监控
│   ├── 通信协议重放攻击
│   └── 端口模糊测试
├── 6. 恶意软件特征与持久化检测
│   ├── 启动项与持久化分析
│   ├── 恶意代码指纹匹配
│   └── 反分析与混淆检测
├── 7. 更新机制安全
│   ├── 固件签名校验测试
│   ├── 更新传输安全性
│   └── 版本回滚防御测试
├── 8. 网络安全评估
├── 9. 调试和开发接口评估
├── 10. 合规性和标准评估
├── 11. 综合安全评估
│   ├── 风险统计
│   ├── CVSS 评分分布
│   └── 威胁指标 (IoCs)
├── 12. 修复建议 (按优先级排序)
└── 附录
```

### 报告模板

详细的报告模板位于：`templates/iot_firmware_report_template.md`

---

## 🔍 使用场景

### 适用场景

✅ **供应商固件安全评估**
- 在部署前评估供应商固件安全性
- 检查默认凭证、后门、已知漏洞

✅ **企业 IoT 设备审计**
- 企业环境中的 IoT 设备安全检查
- 符合性评估和风险分析

✅ **固件恶意软件分析**
- 恶意固件样本分析
- IoC 提取和威胁情报

✅ **逆向工程研究**
- 专有固件格式逆向
- 通信协议分析

✅ **漏洞挖掘**
- 固件中的 0-day 漏洞发现
- 已知漏洞的利用验证

### 不适用场景

❌ **运行时漏洞利用**
- 需要 `performing-iot-security-assessment` 技能包

❌ **硬件调试**
- UART/JTAG 调试需要物理设备访问

❌ **侧信道攻击**
- 需要专门的硬件和测量设备

---

## 📈 工作流程

```mermaid
graph TD
    A[获取固件镜像] --> B[熵值分析与加密检测]
    B --> C{固件是否加密?}
    C -->|是| D[加密识别与解密尝试]
    C -->|否| E[固件提取与文件系统解构]
    D --> E
    E --> F[静态文件系统审计]
    F --> G[二进制文件安全性分析]
    G --> H[CVE 漏洞扫描]
    H --> I[恶意软件检测]
    I --> J[更新机制安全评估]
    J --> K[综合风险评估]
    K --> L[生成安全评估报告]
```

### 详细工作流程

#### 阶段 1: 固件提取与预处理
1. 熵值分析与加密识别
2. 文件系统解构
3. 敏感路径与符号链接审计

#### 阶段 2: 静态文件系统审计
1. 硬编码凭证检索
2. 敏感路径与 Web 根目录扫描
3. 权限加固评估
4. 配置文件安全性

#### 阶段 3: 二进制文件安全性
1. 编译保护机制检测
2. 危险函数调用扫描
3. 第三方库 CVE 关联
4. 字符串与硬编码逻辑分析

#### 阶段 4: 动态仿真与交互测试
1. 固件环境仿真
2. 运行时系统调用监控
3. 通信协议重放攻击
4. 端口模糊测试

#### 阶段 5: 恶意软件特征与持久化检测
1. 启动项与持久化分析
2. 恶意代码指纹匹配
3. 反分析与混淆检测

#### 阶段 6: 更新机制安全
1. 固件签名校验测试
2. 更新传输安全性
3. 版本回滚防御测试

---

## 🎓 最佳实践

### 1. 分析环境隔离

```bash
# 始终使用 Docker 或虚拟机
docker run -it --name firmware-analysis \
    -v ~/firmware-work:/workspace \
    kalilinux/kali-rolling
```

### 2. 固件完整性验证

```bash
# 分析前验证哈希值
md5sum firmware.bin > firmware.md5
sha256sum firmware.bin > firmware.sha256
```

### 3. 分阶段分析

```bash
# 先快速扫描，再深度分析
./scripts/quick_scan.sh firmware.bin
# 根据快速扫描结果决定是否进行完整分析
```

### 4. 结果文档化

```bash
# 所有脚本自动生成时间戳报告
# 报告位置：
# - credential_reports/
# - binary_audit_*/
# - cve_reports/
```

### 5. 加密检测优先

```bash
# 先检查加密，避免浪费时间
binwalk -E firmware.bin
# 如果熵值 ≈ 1.0，固件已加密
```

---

## 🔧 故障排除

### 常见问题

#### 1. 权限问题

```bash
# 给脚本添加执行权限
chmod +x scripts/*.sh

# 需要时使用 sudo
sudo ./scripts/extract_firmware.sh firmware.bin
```

#### 2. 缺少工具

```bash
# 使用自动安装脚本
./scripts/install_tools.sh

# 或手动安装
sudo apt install -y binwalk squashfs-tools yara
pip3 install binwalk yara-python cve-bin-tool
```

#### 3. Docker 问题

```bash
# 删除现有容器
docker rm -f firmware-analysis

# 重新运行设置
./scripts/docker_analysis_setup.sh
```

#### 4. 提取失败

```bash
# 检查固件是否加密
binwalk -E firmware.bin

# 尝试其他提取方法
binwalk -u firmware.bin  # 提取压缩层
binwalk -e firmware.bin  # 简单提取
```

---

## 📖 参考资料

### 标准与规范
- [OWASP IoT Top 10](https://owasp.org/www-project-internet-of-things/)
- [CWE Top 25](https://cwe.mitre.org/top25/)
- [CVE 数据库](https://cve.mitre.org/)

### 工具文档
- [Binwalk 文档](https://github.com/ReFirmLabs/binwalk)
- [Ghidra 文档](https://ghidra-sre.org/)
- [checksec 文档](https://github.com/slimm609/checksec.sh)
- [cve-bin-tool 文档](https://github.com/intel/cve-bin-tool)

### 相关技能包
- `performing-iot-security-assessment` - IoT 设备安全评估（需要物理设备）
- `analyzing-malware-family-relationships-with-malpedia` - 恶意软件家族分析

---

## 🤝 贡献指南

欢迎贡献！请遵循以下准则：

1. **代码规范**
   - 遵循现有代码风格
   - 添加详细的注释和文档
   - 包含使用示例

2. **测试要求**
   - 在 `evals/` 目录添加测试用例
   - 测试多种固件格式
   - 验证报告生成

3. **文档要求**
   - 更新 README.md
   - 添加使用示例
   - 说明依赖关系

4. **提交规范**
   - 清晰的提交消息
   - 描述变更内容
   - 引用相关 Issue

---

## 📜 许可证

本项目采用 Apache-2.0 许可证。详见 [LICENSE](LICENSE) 文件。

---

## 👥 作者

**Mahipal** - *初始工作*

---

## 📮 联系方式

如有问题或建议，请：
- 提交 Issue
- 发起 Pull Request
- 联系维护者

---

## 🌟 致谢

感谢以下项目和工具：
- [Binwalk](https://github.com/ReFirmLabs/binwalk) - 固件分析工具
- [Ghidra](https://ghidra-sre.org/) - 逆向工程框架
- [checksec.sh](https://github.com/slimm609/checksec.sh) - 二进制安全检查
- [cve-bin-tool](https://github.com/intel/cve-bin-tool) - CVE 扫描工具
- [YARA](https://virustotal.github.io/yara/) - 恶意软件识别

---

## 📅 更新日志

### Version 2.1.0 (2026-04-21)
- ✨ 新增 Android IoT 设备深度分析支持
- ✨ 增强内核安全分析功能
- ✨ 改进凭证收集脚本
- 🐛 修复 CVE 扫描报告格式问题
- 📝 完善中文报告模板

### Version 2.0.0 (2026-04-16)
- 🎉 重大更新：完整的自动化脚本套件
- ✨ 新增 Docker 环境支持
- ✨ 新增 CVE 漏洞扫描功能
- ✨ 新增二进制安全审计脚本
- 📝 完善文档和使用示例

### Version 1.0.0 (2026-04-01)
- 🎉 初始版本发布
- ✨ 基础固件提取和分析功能
- ✨ 支持 25+ 种固件格式
- 📝 完整的中文报告模板

---

<div align="center">

**⭐ 如果这个项目对你有帮助，请给个 Star！⭐**

**Made with ❤️ by the IoT Security Community**

</div>
