# areclaw-plugin

**Android Reverse Engineering Command-Line Automation Workspace** -- a [Claude Code](https://docs.anthropic.com/en/docs/claude-code) plugin for Android application security analysis.

<!-- Badges -->
<!-- [![Claude Code Plugin](https://img.shields.io/badge/Claude%20Code-Plugin-blue)](https://github.com/TheQmaks/areclaw-plugin) -->
<!-- [![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE) -->

Static analysis, dynamic instrumentation, traffic interception, secret scanning, and API discovery -- driven by natural language through Claude Code.

## Installation

```bash
# From the Claude Code marketplace
/plugin marketplace add TheQmaks/areclaw-plugin

# Or install directly
/plugin install areclaw@areclaw-plugin
```

After installation, run the dependency checker to verify your environment:

```bash
/check-deps
```

## Commands

| Command | Description |
|---------|-------------|
| `/analyze-apk <package>` | Full 5-phase security analysis (static + dynamic) with OWASP MASTG coverage. Produces a markdown report. |
| `/find-api <package>` | API endpoint discovery via static analysis and Retrofit tracing. Outputs documentation + Postman collection. |
| `/intercept <package>` | Smart traffic interception that auto-detects SSL pinning type and applies the right bypass. |
| `/register <package>` | Automated account registration using temporary email providers with auto-fallback. |
| `/compare-versions <old> <new>` | Diff two APK versions: permissions, APIs, security posture, and code changes. |
| `/check-deps` | Verify all required and optional dependencies are installed and report status. |

## Natural Language Triggers

You do not need to memorize commands. Just describe what you want:

- *"Analyze the security of com.example.app"*
- *"Find all API endpoints in this APK"*
- *"Intercept traffic from com.example.app and bypass SSL pinning"*
- *"Register a test account for com.example.app"*
- *"Compare version 2.1 and 2.3 of com.example.app"*
- *"Scan this APK for hardcoded secrets"*
- *"Hook the login function and trace crypto operations"*
- *"Decompile and look for Firebase keys"*

## Key Features

### 15 Frida Scripts for Dynamic Analysis

Ready-to-use instrumentation scripts covering the most common security research tasks:

- **SSL pinning bypass** -- OkHttp, Conscrypt, TrustManager, network_security_config
- **Root detection bypass** -- RootBeer, file checks, shell commands, native hooks
- **Anti-Frida evasion** -- maps scanning, port detection, string checks, thread monitoring, ptrace
- **HTTP logging** -- OkHttp interceptors, HttpURLConnection, WebView requests
- **API tracing** -- Retrofit interface discovery with endpoint/method/annotation extraction
- **Crypto tracing** -- Cipher, MessageDigest, Mac, SecretKey operations with key material
- **Class enumeration**, **SharedPreferences monitoring**, **intent monitoring**
- **DEX/SO loader detection** with automatic dumping of dynamically loaded code
- **Reflection tracing** for defeating reflection-based obfuscation
- **WebView interception** for hybrid app JS bridge auditing
- **Native instruction tracing** via Frida Stalker (ARM64)
- **Cross-thread stack traces** linking Thread, Executor, Handler, and Coroutines

### OWASP MASTG Coverage

The `/analyze-apk` command follows OWASP Mobile Application Security Testing Guide categories: data storage, cryptography, authentication, network security, platform interaction, code quality, and anti-tampering.

### Secret Scanning

Multiple layers of secret detection:

- **trufflehog** -- 800+ detector types with live credential validation against decompiled source
- **apkleaks** -- APK-specific secret and URL pattern scanning
- **crypto-tracer.js** -- Runtime capture of encryption keys, IVs, and digests on a live device

### Traffic Interception Pipeline

End-to-end workflow from capture to documentation:

1. SSL pinning bypass via Frida (auto-selects strategy based on pinning type)
2. HTTP request/response logging
3. Automatic conversion to Postman collections or OpenAPI specs via mitmproxy2swagger

### Stealth Frida (phantom-frida)

For apps with aggressive anti-instrumentation, the plugin supports [phantom-frida](https://github.com/TheQmaks/phantom-frida) -- a stealth Frida server with randomized binary name, port, and string obfuscation to evade detection.

## Requirements

| Requirement | Version | Notes |
|-------------|---------|-------|
| Java (JDK) | 17+ | Required for jadx, apktool, deobfuscators |
| Python | 3.10+ | Required for Frida, objection, and pip-based tools |
| adb | Any | Android SDK Platform-Tools |
| jadx | Any | APK/DEX to Java decompiler |
| apktool | Any | APK disassembly and rebuild |
| frida-tools | Any | `pip install frida-tools` |
| objection | Any | `pip install objection` |

**Optional but recommended:**

| Tool | Purpose |
|------|---------|
| apkid | Packer, obfuscator, and protector detection |
| trufflehog | Secret scanning with 800+ detectors and live validation |
| apkleaks | APK-specific secret and URL extraction |
| justapk | Multi-source APK downloader (APK20, F-Droid, APKPure, APKMirror, Uptodown, APKCombo) |
| mitmproxy | Full HTTP/HTTPS proxy for traffic interception |

A rooted Android device or emulator is needed for dynamic analysis (Frida, traffic interception, runtime hooks).

## Repository Structure

```
areclaw-plugin/
├── plugins/
│   └── areclaw/
│       ├── commands/                    # Claude Code slash commands
│       └── skills/
│           └── android-security/
│               ├── references/          # OWASP checklists, analysis guides
│               └── scripts/
│                   ├── check-deps.sh    # Dependency verification
│                   ├── install-deps.py  # Automated installer (14 tools + 21 pip packages)
│                   ├── setup-env.sh     # PATH configuration (Git Bash / WSL / Linux)
│                   ├── frida/           # 15 Frida instrumentation scripts
│                   └── pytools/         # Python utilities (UI explorer, traffic converter, updater)
├── LICENSE
└── README.md
```

## Supported Platforms

| Platform | Status |
|----------|--------|
| Windows 10/11 (Git Bash / MSYS) | Primary development and testing platform |
| WSL (Windows Subsystem for Linux) | Supported |
| Linux | Supported |
| macOS | Supported (less tested) |

## How It Compares

Most Android RE tooling requires juggling dozens of CLI tools, remembering flags, and writing glue scripts. areclaw-plugin brings these into a single Claude Code session where you describe your goal in plain language and the agent orchestrates the right tools, in the right order, with the right arguments.

- **14 standalone tools + 21 pip packages** managed by a single installer
- **15 purpose-built Frida scripts** covering SSL bypass, root bypass, anti-Frida evasion, crypto tracing, and more
- **Full dynamic analysis** -- not just static decompilation, but runtime instrumentation on real devices
- **OWASP MASTG-aligned** analysis workflow with structured reporting
- **Traffic interception pipeline** from SSL bypass through to Postman/OpenAPI export
- **Stealth Frida** support for apps with anti-instrumentation protections

## Disclaimer

This tool is intended exclusively for **lawful purposes**:

- Security research on applications you own or have written authorization to test
- Authorized penetration testing under a signed agreement
- Capture The Flag (CTF) competitions
- Educational use and academic research

**Do not use this tool to analyze applications without proper authorization.** The authors are not responsible for any misuse. Respect applicable laws and the terms of service of the applications you analyze.

## License

[MIT](LICENSE)

This plugin integrates multiple open-source tools, each under their own license. See individual tool repositories for details.
