# Setup Guide: Areclaw Android Security Environment

## Requirements

| Dependency | Minimum Version | Purpose |
|---|---|---|
| Java JDK | 17+ | Required by jadx, apktool, uber-apk-signer, deobfuscation tools |
| Python | 3.10+ | Required for pytools, Frida bindings, LIEF, capstone, unicorn, triton |
| Android SDK | Latest platform-tools | adb, aapt2, emulator |
| Git | 2.x | Tool installation and updates |

---

## Initial Installation

### install-deps.py (Automated Tool Installer)

The installer downloads and configures all tools into the `tools/` directory:

```bash
# Full installation (all tools)
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py

# Update existing tools to latest versions
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --update

# Update only tools (skip Python dependencies)
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --update --tools-only

# Install specific tool only
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --tool jadx
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --tool phantom-frida
```

The installer handles:
- Downloading pre-built binaries from GitHub Releases
- Extracting and placing tools in the correct `tools/` subdirectories
- Downloading phantom-frida stealth server (weekly builds)
- Installing Python pip dependencies (frida-tools, lief, capstone, unicorn, etc.)

### setup-env.sh (Environment Configuration)

**Run this at the start of every session:**

```bash
source ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/setup-env.sh
```

This script:
- Sets `$ANDROID_RE_HOME` to the project root
- Adds `tools/jadx/bin/`, `tools/dex2jar/`, radare2, and other tool directories to `$PATH`
- Auto-detects the Ghidra version and sets the correct analyzeHeadless path
- Configures `$ANDROID_SDK_ROOT` for adb/aapt2

---

## Tool Paths Reference

After running `source ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/setup-env.sh`, all tools are accessible. Here is the complete table:

### Static Analysis Tools

| Tool | Path / Command | Purpose |
|---|---|---|
| jadx | `tools/jadx/bin/jadx` | DEX to Java decompilation |
| jadx-gui | `tools/jadx/bin/jadx-gui` | Interactive decompiler GUI |
| apktool | `apktool` (in PATH after setup-env.sh) | APK to smali + resources |
| dex2jar | `d2j-dex2jar.sh` (in PATH) | DEX to JAR conversion |
| Ghidra | `tools/ghidra/ghidra_*_PUBLIC/support/analyzeHeadless` (auto-detected) | Native .so analysis |
| radare2 | `r2` (in PATH) | CLI binary analysis |

### Signing and Repackaging

| Tool | Path / Command | Purpose |
|---|---|---|
| uber-apk-signer | `java -jar tools/uber-apk-signer/uber-apk-signer.jar` | Sign modified APKs |
| apk.sh | `bash tools/apk.sh/apk.sh` | APK manipulation + Frida gadget injection |

### Deobfuscation Tools

| Tool | Path / Command | Purpose |
|---|---|---|
| java-deobfuscator | `java -jar tools/java-deobfuscator/deobfuscator.jar` | String decryption, flow deobfuscation (Zelix, Stringer, Allatori, DashO) |
| threadtear | `java -jar tools/threadtear/threadtear.jar` | GUI for string decryption, flow analysis, reflection removal |
| narumii Deobfuscator | `java -jar tools/narumii-deobfuscator/Deobfuscator.jar` | String/flow/number deobfuscation |
| simplify | `java -jar tools/simplify/simplify.jar` | Dalvik virtual execution deobfuscation |

### Dynamic Analysis Tools

| Tool | Command | Purpose |
|---|---|---|
| frida | `frida -U -f <pkg> -l <script.js>` | JavaScript injection into processes |
| frida (attach) | `frida -U <pkg> -l <script.js>` | Attach to running process |
| frida-ps | `frida-ps -U` | List processes on device |
| objection | `objection -g <pkg> explore` | Runtime exploration framework |
| sosaver | `sosaver -p <pkg> -o output/` | Dump .so from memory |
| clsdumper | `clsdumper -p <pkg> -o output/` | Dump DEX from runtime (9 strategies for packed apps) |
| jnitrace | `jnitrace -l <lib.so> <pkg>` | Trace JNI API calls |
| fridump | `fridump3 -U -s <pkg> -o dump/` | Dump process memory via Frida |

### Secret Scanning

| Tool | Command | Purpose |
|---|---|---|
| trufflehog | `trufflehog filesystem <path>/` | 800+ secret types, validates if credentials are live |
| apkleaks | `apkleaks -f <apk>` | Scan APK for hardcoded URLs, API keys, secrets |
| apkid | `apkid <apk>` | Detect packer, obfuscator, anti-debug, anti-VM |

### APK Download and Utilities

| Tool | Command | Purpose |
|---|---|---|
| justapk | `justapk download <pkg>` | Multi-source APK downloader (APK20, F-Droid, APKPure, APKMirror, Uptodown, APKCombo) |
| Il2CppDumper | `tools/il2cppdumper/Il2CppDumper.exe` | Unity IL2CPP metadata recovery |
| mitmproxy2swagger | `mitmproxy2swagger -i <flow> -o api.yaml -p <url>` | Traffic to OpenAPI spec |

### Phantom-Frida (Stealth Frida Server)

| Item | Path | Purpose |
|---|---|---|
| Server binary | `tools/phantom-frida/<name>-server` | Stealth Frida server (name from build-info.json) |
| Build info | `tools/phantom-frida/build-info.json` | Current name, port, version |

### Android SDK Tools

| Tool | Path / Command | Purpose |
|---|---|---|
| adb | `$ANDROID_SDK_ROOT/platform-tools/adb` | Android Debug Bridge |
| aapt2 | `aapt2` (in PATH) | Android Asset Packaging Tool |

---

## Frida Scripts

All 15 Frida scripts are located at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/`:

| Script | Usage |
|---|---|
| ssl-bypass.js | `frida -U -f <pkg> -l ssl-bypass.js` |
| root-bypass.js | `frida -U -f <pkg> -l root-bypass.js` |
| http-logger.js | `frida -U -f <pkg> -l http-logger.js` (logs JSON to stdout) |
| api-tracer.js | Retrofit interface discovery |
| enum-classes.js | List all app classes |
| crypto-tracer.js | Cipher/digest/key logging |
| shared-prefs-monitor.js | SharedPreferences read/write monitor |
| intent-monitor.js | Activity/broadcast/service intent monitor |
| hook-template.js | Edit TARGET_CLASS/TARGET_METHOD, then run |
| anti-frida-bypass.js | Multi-layer: maps, ports, strings, threads, ptrace, CT bypass |
| stalker-tracer.js | Native instruction tracing via Frida Stalker (ARM64 SVC, calls) |
| stacktrace-helper.js | Cross-thread stack trace linking |
| dex-loader-monitor.js | Runtime DEX/SO loading detection + auto-dump |
| reflection-tracer.js | Reflection-based obfuscation defeat |
| webview-interceptor.js | Hybrid app JS bridge monitoring + URL/settings audit |

---

## Workspace Layout

```
workspace/
├── samples/        # APK files
├── output/         # Decompiled code (per-package directories)
├── reports/        # Analysis reports (markdown)
├── patches/        # Modified/repackaged APKs
├── credentials/    # Test account credentials
├── traffic/        # Intercepted HTTP traffic
└── collections/    # Postman collections
```

### Output Conventions

| Output Type | Path Pattern |
|---|---|
| Reports | `workspace/reports/<pkg>-<YYYY-MM-DD>.md` |
| Credentials | `workspace/credentials/<pkg>.json` |
| Traffic logs | `workspace/traffic/<pkg>-traffic.json` |
| Postman collections | `workspace/collections/<pkg>.json` |

---

## Device / Emulator Setup

### Physical Device Requirements

- USB debugging enabled (Developer Options)
- Rooted (recommended) for full Frida access, file system inspection, iptables rules
- ADB authorized (`adb devices` shows device as "device", not "unauthorized")

### Emulator Setup

```bash
# List available system images
sdkmanager --list | grep "system-images"

# Install a recommended image (Google APIs, no Play Store for root access)
sdkmanager "system-images;android-33;google_apis;x86_64"

# Create AVD
avdmanager create avd -n reversing -k "system-images;android-33;google_apis;x86_64"

# Start emulator with writable system partition
emulator -avd reversing -writable-system -no-snapshot-load
```

### ADB Port Forwarding for Frida

```bash
# Standard Frida server
adb forward tcp:27042 tcp:27042

# Phantom-Frida (custom port from build-info.json)
adb forward tcp:<PORT> tcp:<PORT>
```

### Verify Device Connection

```bash
# Check device is connected
adb devices

# Check Frida can see the device
frida-ps -U

# Test adb shell access
adb shell whoami
```

---

## Phantom-Frida Setup

Phantom-frida is a stealth Frida server that evades 16 detection vectors. It is pre-built and auto-downloaded by `install-deps.py`.

### Deploy to Device

```bash
# Read the current server name and port
cat tools/phantom-frida/build-info.json
# Output: {"name": "<NAME>", "port": <PORT>, "version": "...", ...}

# Push to device
adb push tools/phantom-frida/<NAME>-server /data/local/tmp/<NAME>-server
adb shell chmod 755 /data/local/tmp/<NAME>-server

# Start in daemon mode
adb shell /data/local/tmp/<NAME>-server -D &

# Forward the custom port
adb forward tcp:<PORT> tcp:<PORT>

# Connect with Frida
frida -H 127.0.0.1:<PORT> -f com.example.app -l script.js
```

### Update Phantom-Frida

```bash
# Download latest weekly build
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --update --tools-only
```

---

## Python Tools

### ui_explorer.py (UIAutomator Interaction)

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py <command>
```

Automates UI interaction on the device via UIAutomator for automated testing scenarios.

### traffic_to_collection.py (Traffic to Postman)

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/traffic_to_collection.py frida <traffic-file> --name "<collection name>" --output <output-file>
```

Converts intercepted traffic files into Postman collections for API documentation and replay.

### check_updates.py (Tool Version Checker)

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/check_updates.py
```

Verifies all installed tools are at their latest versions and reports available updates. Run periodically before analysis sessions.

### tema (Temporary Email)

```bash
tema <command>
```

Temporary email management with 7 providers and auto-fallback. Installed via pip (`pip install tema`). Used for automated account registration during testing.

---

## Troubleshooting

| Problem | Solution |
|---|---|
| `jadx: command not found` | Run `source ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/setup-env.sh` to configure PATH |
| jadx runs out of memory on large APKs | Use `jadx -Xmx4g -d output app.apk` or set `JAVA_OPTS="-Xmx4g"` |
| `frida: command not found` | Install with `pip install frida-tools` |
| Frida cannot find device | Ensure `adb devices` shows the device, then try `frida-ps -U` |
| Frida crashes on attach | Device Frida server version must match pip frida version exactly |
| Phantom-frida port conflict | Read `build-info.json` for the correct port; use `adb forward` |
| apktool fails on newer APKs | Update apktool: `python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --update --tool apktool` |
| clsdumper fails to dump | Try different strategies; some packers require Frida-based manual dump |
| `ANDROID_SDK_ROOT` not set | Set it in your shell profile or let `setup-env.sh` auto-detect |
| Python import errors | Ensure you are using the correct Python (3.10+) with pip dependencies installed |
