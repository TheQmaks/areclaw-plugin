# Tool Reference: Complete Areclaw Toolkit

Comprehensive reference for every tool in the Areclaw Android security analysis environment. For each tool: purpose, installation location, basic usage, and common commands.

---

## Static Analysis Tools

### jadx (DEX to Java Decompiler)

**Purpose:** Decompile APK/DEX/AAR files to readable Java source code. The primary decompilation tool for most analyses.

**Path:** `tools/jadx/bin/jadx`

```bash
# Basic decompilation
jadx -d workspace/output/com.example.app workspace/samples/base.apk

# With deobfuscation (rename obfuscated a/b/c classes)
jadx -d workspace/output/com.example.app --deobf workspace/samples/base.apk

# Increase memory for large APKs
jadx -Xmx4g -d workspace/output/com.example.app workspace/samples/base.apk

# Show partial output for methods that fail decompilation
jadx -d output --show-bad-code app.apk

# Export as Gradle project (useful for IDE import)
jadx -d output --export-gradle app.apk

# Decompile specific class
jadx -d output --class "com.example.app.MainActivity" app.apk
```

### apktool (APK Disassembler/Reassembler)

**Purpose:** Decode APK resources (XML layouts, drawables, strings) and disassemble DEX to smali bytecode. Essential for repackaging modified APKs.

**Path:** `apktool` (in PATH after setup-env.sh)

```bash
# Decode APK to smali + resources
apktool d -o workspace/output/com.example.app-smali app.apk

# Decode without decompiling DEX (resources only)
apktool d -s app.apk -o resources_only/

# Rebuild APK from decoded directory
apktool b app_decoded/ -o patched.apk

# Force rebuild (ignore errors)
apktool b --force-all app_decoded/ -o patched.apk
```

### dex2jar (DEX to JAR Converter)

**Purpose:** Convert Android DEX bytecode to standard Java JAR files. Useful as an intermediate step for tools that only work on JVM bytecode.

**Path:** `d2j-dex2jar.sh` (in PATH after setup-env.sh)

```bash
# Convert APK/DEX to JAR
d2j-dex2jar.sh app.apk -o output.jar

# Convert specific DEX file
d2j-dex2jar.sh classes2.dex -o classes2.jar
```

### Ghidra (Binary Analysis Framework)

**Purpose:** Advanced disassembly, decompilation, and analysis of native ARM/ARM64 shared libraries (.so files). Headless mode enables scripted analysis.

**Path:** `tools/ghidra/ghidra_*_PUBLIC/support/analyzeHeadless` (version auto-detected by setup-env.sh)

```bash
# Headless analysis: import and auto-analyze a .so
analyzeHeadless /tmp/ghidra_project ProjectName \
  -import lib/arm64-v8a/libnative.so \
  -postScript AnalyzeJNI.java

# Import with specific processor
analyzeHeadless /tmp/ghidra_project ProjectName \
  -import libnative.so \
  -processor AARCH64:LE:64:v8A

# Run a script on an existing project
analyzeHeadless /tmp/ghidra_project ProjectName \
  -process libnative.so \
  -postScript ExportFunctions.java
```

### radare2 (CLI Binary Analysis)

**Purpose:** Lightweight CLI disassembler and binary analysis tool. Supports ARM, ARM64, DEX, and many other formats. Scriptable via r2pipe.

**Path:** `r2` (in PATH after setup-env.sh)

```bash
# Analyze Android .so with auto-analysis
r2 -A lib/arm64-v8a/libnative.so

# Common r2 commands (inside r2 shell)
# afl             — list all functions
# pdf @ sym.func  — disassemble a function
# VV @ main       — visual graph mode
# /x deadbeef     — search hex pattern
# iz              — list strings
# ii              — list imports
# ie              — list exports
# iS              — list sections

# Analyze DEX file
r2 -A classes.dex
# ic              — list classes
# icm ClassName   — list methods of a class

# r2frida: live analysis on device
r2 frida://usb//<pkg>
# \il             — list loaded libraries
# \ic com.target  — list classes matching pattern
# \dm             — list memory maps
```

---

## Deobfuscation Tools

### java-deobfuscator

**Purpose:** Automated Java bytecode deobfuscation with specific transformers for known obfuscators (Zelix KlassMaster, Stringer, Allatori, DashO).

**Path:** `java -jar tools/java-deobfuscator/deobfuscator.jar`

```bash
# General usage
java -jar tools/java-deobfuscator/deobfuscator.jar \
  -input obfuscated.jar \
  -output deobfuscated.jar \
  -transformer <transformer>

# Zelix KlassMaster string decryption
java -jar tools/java-deobfuscator/deobfuscator.jar \
  -input app.jar -output clean.jar \
  -transformer zelix.StringEncryptionTransformer

# Stringer string decryption
java -jar tools/java-deobfuscator/deobfuscator.jar \
  -input app.jar -output clean.jar \
  -transformer stringer.StringDecryptionTransformer

# Allatori string decryption
java -jar tools/java-deobfuscator/deobfuscator.jar \
  -input app.jar -output clean.jar \
  -transformer allatori.StringEncryptionTransformer
```

| Obfuscator Pattern | Transformer |
|---|---|
| `ZKM` in strings, control flow mangling | `zelix.StringEncryptionTransformer` |
| Stringer encrypted strings | `stringer.StringDecryptionTransformer` |
| Allatori string encryption | `allatori.StringEncryptionTransformer` |
| DashO control flow | DashO transformers |

### threadtear

**Purpose:** GUI-based deobfuscation tool for string decryption, control flow analysis, and reflection removal. Supports multiple deobfuscation passes.

**Path:** `java -jar tools/threadtear/threadtear.jar`

```bash
# Launch GUI
java -jar tools/threadtear/threadtear.jar
```

Best used when multiple obfuscation layers are present. Apply in order: string decryption, then flow deobfuscation, then reflection removal.

### narumii Deobfuscator

**Purpose:** Specialized deobfuscation for number obfuscation and string encryption patterns.

**Path:** `java -jar tools/narumii-deobfuscator/Deobfuscator.jar`

```bash
java -jar tools/narumii-deobfuscator/Deobfuscator.jar
```

### simplify

**Purpose:** Dalvik virtual execution deobfuscation. Runs obfuscated code in a virtual machine and records results, performing constant propagation, dead code elimination, and unreflection.

**Path:** `java -jar tools/simplify/simplify.jar`

```bash
# Deobfuscate entire APK
java -jar tools/simplify/simplify.jar -i obfuscated.apk -o deobfuscated.apk

# Process specific package only
java -jar tools/simplify/simplify.jar -i app.apk -o clean.apk --include "com.target.*"
```

---

## Dynamic Analysis Tools

### Frida (Runtime Instrumentation)

**Purpose:** Inject JavaScript into running Android processes for hooking, tracing, and modifying behavior at runtime.

**Path:** `frida` (pip installed)

```bash
# Spawn and inject (recommended — hooks app from start)
frida -U -f com.example.app -l script.js

# Attach to running process
frida -U com.example.app -l script.js

# Multiple scripts
frida -U -f com.example.app \
  -l ssl-bypass.js \
  -l http-logger.js

# List processes on device
frida-ps -U

# Connect via network (phantom-frida)
frida -H 127.0.0.1:<PORT> -f com.example.app -l script.js

# REPL mode (interactive)
frida -U -f com.example.app
# Then type JavaScript directly
```

### objection (Runtime Exploration)

**Purpose:** High-level runtime exploration framework built on Frida. Provides pre-built commands for common tasks without writing JavaScript.

**Path:** `objection` (pip installed)

```bash
# Start exploration session
objection -g com.example.app explore

# Inject bypass before app starts
objection -g com.example.app explore \
  --startup-command "android sslpinning disable"
```

| Objection Command | Description |
|---|---|
| `android root disable --quiet` | Bypass root detection silently |
| `android sslpinning disable --quiet` | Auto-bypass basic SSL pinning |
| `android hooking set return_value <method> true` | Force method return value |
| `android intent launch_activity <name>` | Launch hidden/non-exported activities |
| `android hooking list classes` | List all loaded classes |
| `android hooking search classes <query>` | Search classes by name |
| `android hooking list class_methods <class>` | List methods of a class |
| `android hooking watch class <class>` | Monitor all method calls |
| `android keystore list` | Dump Android Keystore entries |
| `android clipboard monitor` | Monitor clipboard changes |
| `memory dump all <output>` | Dump entire process memory |

### clsdumper (Runtime DEX Dumper)

**Purpose:** Dump decrypted DEX from packed/protected apps at runtime. Supports 9 different dumping strategies for various packers (360, Tencent, Baidu, ijiami, DexProtector).

**Path:** `clsdumper` (pip installed)

```bash
# Dump DEX from running app
clsdumper -p com.example.app -o workspace/output/
```

### sosaver (Memory .so Dumper)

**Purpose:** Dump native shared libraries (.so) from process memory. Useful when .so files are encrypted on disk but decrypted in memory.

**Path:** `sosaver` (pip installed)

```bash
sosaver -p com.example.app -o workspace/output/
```

### jnitrace (JNI Call Tracer)

**Purpose:** Trace all JNI API calls made by a specific native library. Reveals which JNI functions are called, with arguments.

**Path:** `jnitrace` (pip installed)

```bash
jnitrace -l libnative.so com.example.app
```

### fridump (Memory Dumper)

**Purpose:** Dump entire process memory via Frida for offline analysis (searching for secrets, tokens, decrypted data).

**Path:** `fridump3` (pip installed)

```bash
fridump3 -U -s com.example.app -o dump/
```

---

## Secret Scanning Tools

### trufflehog

**Purpose:** Deep secret scanning with 800+ secret type detectors. Critically, it validates whether discovered credentials are actually live by testing them against real APIs.

**Command:** `trufflehog` (must be on PATH; install via `install-deps.py`)

```bash
# Scan decompiled source
trufflehog filesystem workspace/output/com.example.app/

# JSON output for parsing
trufflehog filesystem workspace/output/com.example.app/ --json

# Detects: AWS, GCP, Azure, Stripe, Slack, GitHub, SendGrid,
# Twilio, Mailchimp, HubSpot, and 790+ more services
```

### apkleaks

**Purpose:** Fast APK-specific scanner for hardcoded URLs, API keys, and secrets. Scans the APK directly (no decompilation needed).

**Path:** `apkleaks` (pip installed)

```bash
# Basic scan
apkleaks -f workspace/samples/base.apk

# JSON output
apkleaks -f workspace/samples/base.apk --json -o workspace/reports/secrets.json
```

**Best practice:** Use both apkleaks (fast, APK-aware) and trufflehog (deep, validates credentials) for comprehensive coverage.

### apkid (Protection Detection)

**Purpose:** Identify the packer, obfuscator, anti-debug, and anti-VM protections applied to an APK. Critical first step that determines the analysis strategy.

**Path:** `apkid` (pip installed)

```bash
apkid app.apk
```

Detects: ProGuard, R8, DexGuard, DexProtector, Arxan, Promon, 360 jiagu, Tencent Legu, Baidu, ijiami, and many more.

---

## APK Download and Manipulation

### justapk (Multi-Source APK Downloader)

**Purpose:** Download APKs from app stores without needing a device. Automatically falls back across 6 sources.

**Path:** `justapk` (pip installed)

```bash
# Download with auto-fallback (APK20 → F-Droid → APKPure → APKMirror → Uptodown → APKCombo)
justapk download com.example.app -o workspace/samples/

# Use specific source
justapk download com.example.app -s apkpure -o workspace/samples/

# Search for apps
justapk search "app name"

# Get app info
justapk info com.example.app
```

### apk.sh (APK Manipulation)

**Purpose:** All-in-one APK manipulation tool. Pull from device (handles split APKs), decode, and patch with Frida gadget injection.

**Path:** `bash tools/apk.sh/apk.sh`

```bash
# Pull APK from device (handles split APKs)
bash tools/apk.sh/apk.sh pull com.example.app

# Decode APK (apktool wrapper)
bash tools/apk.sh/apk.sh decode app.apk

# Patch: inject Frida gadget automatically
bash tools/apk.sh/apk.sh patch app.apk --arch arm64

# Patch with Frida gadget config (for custom scripts)
bash tools/apk.sh/apk.sh patch app.apk --arch arm64 --gadget-conf config.json
```

### uber-apk-signer

**Purpose:** Sign APKs after modification. Handles v1, v2, and v3 signing automatically.

**Path:** `java -jar tools/uber-apk-signer/uber-apk-signer.jar`

```bash
java -jar tools/uber-apk-signer/uber-apk-signer.jar -a workspace/patches/modified.apk
```

### Il2CppDumper (Unity IL2CPP)

**Purpose:** Recover type information, method names, and class structures from Unity IL2CPP compiled games. Without this, reversing Unity IL2CPP is nearly impossible.

**Path:** `tools/il2cppdumper/Il2CppDumper.exe`

```bash
# Extract files from APK first
unzip app.apk lib/arm64-v8a/libil2cpp.so \
  assets/bin/Data/Managed/Metadata/global-metadata.dat -d workspace/output/

# Run Il2CppDumper
tools/il2cppdumper/Il2CppDumper.exe \
  workspace/output/lib/arm64-v8a/libil2cpp.so \
  workspace/output/assets/bin/Data/Managed/Metadata/global-metadata.dat \
  workspace/output/il2cpp/
```

Generates: dummy DLLs, Ghidra/IDA scripts for symbol restoration, and a `dump.cs` with all recovered type information.

---

## Phantom-Frida (Stealth Frida Server)

**Purpose:** A stealth Frida server that evades 16 detection vectors: process name, /proc/self/maps, threads, memfd, symbols, SELinux, libc hooks, D-Bus, port, interfaces, internal symbols, GType, temp paths, binary strings, build config, asset directory.

**Path:** `tools/phantom-frida/`

```bash
# Read current build info
cat tools/phantom-frida/build-info.json
# {"name": "<NAME>", "port": <PORT>, "version": "...", ...}

# Deploy to device
adb push tools/phantom-frida/<NAME>-server /data/local/tmp/<NAME>-server
adb shell chmod 755 /data/local/tmp/<NAME>-server
adb shell /data/local/tmp/<NAME>-server -D &

# Forward custom port
adb forward tcp:<PORT> tcp:<PORT>

# Connect
frida -H 127.0.0.1:<PORT> -f com.example.app -l script.js

# Update to latest weekly build
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py --update --tools-only
```

---

## Python Libraries

These libraries are available for import in custom Python scripts:

### LIEF (Binary Manipulation)

```python
import lief

# Parse and modify ELF .so
elf = lief.parse("libnative.so")
for sym in elf.exported_symbols:
    print(f"{sym.name} @ 0x{sym.value:x}")

# Patch bytes at offset
elf.patch_address(0x1234, [0x00, 0x00, 0xA0, 0xE3])  # MOV R0, #0
elf.write("libnative_patched.so")

# Parse DEX file
dex = lief.DEX.parse("classes.dex")
for cls in dex.classes:
    print(cls.fullname)

# Parse OAT/VDEX (Android runtime formats)
oat = lief.OAT.parse("boot.oat")
vdex = lief.VDEX.parse("boot.vdex")
```

### capstone (Disassembly)

```python
from capstone import *

# ARM64 disassembly
md = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
for insn in md.disasm(code_bytes, 0x1000):
    print(f"0x{insn.address:x}: {insn.mnemonic} {insn.op_str}")

# ARM32 disassembly
md32 = Cs(CS_ARCH_ARM, CS_MODE_ARM)
```

### unicorn (CPU Emulation)

```python
from unicorn import *
from unicorn.arm64_const import *

mu = Uc(UC_ARCH_ARM64, UC_MODE_ARM)
mu.mem_map(0x1000, 0x4000)   # code
mu.mem_map(0x80000, 0x4000)  # stack
mu.reg_write(UC_ARM64_REG_SP, 0x82000)

with open("libcrypto.so", "rb") as f:
    code = f.read()
mu.mem_write(0x1000, code)

mu.reg_write(UC_ARM64_REG_X0, input_value)
mu.emu_start(0x1000 + function_offset, 0x1000 + function_end)
result = mu.reg_read(UC_ARM64_REG_X0)
```

### triton (Symbolic Execution)

```python
from triton import *

ctx = TritonContext(ARCH.AARCH64)
# Symbolic execution + taint analysis on ARM
# Defeats O-LLVM, opaque predicates, MBA obfuscation
```

### r2pipe (Radare2 Scripting)

```python
import r2pipe

r = r2pipe.open("lib.so")
r.cmd("aaa")          # Full analysis
print(r.cmd("afl"))   # List functions
print(r.cmd("iz"))    # List strings
r.quit()
```

### androidemu (Android .so Emulation)

```python
from androidemu.emulator import Emulator

# Emulate Android .so with JNI support
# Call native functions without a device (ARM32 only)
emu = Emulator()
```

### Androguard (APK Analysis API)

```python
from androguard.misc import AnalyzeAPK

a, d, dx = AnalyzeAPK("app.apk")
# a = APK info (manifest, permissions, activities)
# d = DalvikVMFormat (classes, methods, strings)
# dx = Analysis (xrefs, call graphs)
```

---

## Python Tools (pytools/)

### ui_explorer.py

**Purpose:** UIAutomator-based device interaction for automated testing and UI exploration.

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py <command>
```

### traffic_to_collection.py

**Purpose:** Convert intercepted HTTP traffic files into Postman collections for API documentation and replay testing.

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/traffic_to_collection.py frida <traffic-file> --name "<collection name>" --output <output-file>
```

### check_updates.py

**Purpose:** Verify all installed tools are at their latest versions. Reports available updates.

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/check_updates.py
```

### tema (Temporary Email)

**Purpose:** Temporary email management with auto-fallback across 7 providers. Used for automated account registration.

```bash
# Install
pip install tema

# Usage
tema <command>
```

---

## mitmproxy2swagger (Traffic to API Docs)

**Purpose:** Automatically generate OpenAPI specifications from mitmproxy traffic captures. Essential for documenting discovered APIs.

```bash
# Step 1: Capture traffic with mitmproxy
mitmdump -w traffic.flow

# Step 2: Generate OpenAPI spec
mitmproxy2swagger -i traffic.flow -o api.yaml -p https://api.example.com

# With request/response examples included
mitmproxy2swagger -i traffic.flow -o api.yaml -p https://api.example.com --examples
```

---

## ADB Quick Reference

Common adb commands used during Android security analysis:

| Task | Command |
|---|---|
| List packages | `adb shell pm list packages -f \| grep <keyword>` |
| Get APK path | `adb shell pm path <pkg>` |
| Pull APK | `adb pull <path>` |
| Current activity | `adb shell dumpsys activity activities \| grep mResumedActivity` |
| Filtered logcat | `adb logcat --pid=$(adb shell pidof <pkg>)` |
| Install APK | `adb install -r patched.apk` |
| Forward port | `adb forward tcp:27042 tcp:27042` |
| App files (debuggable) | `adb shell run-as <pkg> ls /data/data/<pkg>/` |
| Read SharedPrefs | `adb shell run-as <pkg> cat /data/data/<pkg>/shared_prefs/<file>.xml` |
| SQLite query | `adb shell run-as <pkg> sqlite3 /data/data/<pkg>/databases/<db>` |
| Screenshot | `adb shell screencap -p /sdcard/screen.png && adb pull /sdcard/screen.png` |
| Input text | `adb shell input text "string"` |
| Key event | `adb shell input keyevent <code>` (BACK=4, HOME=3, ENTER=66) |
| Start activity | `adb shell am start -n <pkg>/<activity>` |
| Send broadcast | `adb shell am broadcast -a <action> -e <key> <value>` |
| Force stop | `adb shell am force-stop <pkg>` |
| Package info | `adb shell dumpsys package <pkg>` |
| Content provider | `adb shell content query --uri content://<authority>/` |
| Backup | `adb backup -f backup.ab -noapk <pkg>` |
| Disable verify | `adb shell settings put global verifier_verify_adb_installs 0` |
