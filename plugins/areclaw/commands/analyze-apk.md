---
allowed-tools: Bash, Read, Glob, Grep, Write, Edit
description: Full 5-phase security analysis of an Android application — from APK acquisition to report
user-invocable: true
argument-hint: <package-name or path/to/app.apk>
argument: package name (com.example.app) or path to an APK file to analyze
---

# /analyze-apk

Perform a comprehensive security analysis of an Android application. This covers APK acquisition, reconnaissance, static analysis, dynamic analysis, and report generation. The workflow adapts its strategy based on what protections and frameworks the app uses.

## Instructions

### 1. Parse input and acquire the APK

If the user provided a file path (contains `/` or `\` or ends in `.apk`), use it directly. If the user provided a package name, acquire the APK:

```bash
# Option A: Pull from connected device
adb shell pm path <package-name>
adb pull <device-path> workspace/samples/

# Option B: Download from store (no device needed)
justapk download <package-name> -o workspace/samples/
```

Set `$APK` to the path to the APK file and `$PKG` to the package name for all subsequent steps.

### 2. Perform reconnaissance to determine analysis strategy

Run protection and framework detection to decide how to approach the app. Do not skip this phase — it determines everything that follows.

```bash
# Protection detection
apkid $APK

# Check native libraries
unzip -l $APK | grep '\.so' | head -20

# Detect framework (Flutter, React Native, Unity, etc.)
unzip -l $APK | grep -E 'flutter|react|index\.android\.bundle|il2cpp|global-metadata'

# Quick manifest extraction
apktool d -s -f -o /tmp/apk_quick $APK
```

Read `AndroidManifest.xml` from the extracted output. Based on findings, decide the approach:
- **Flutter** — Focus on network interception; limited static analysis of Dart.
- **React Native** — Extract and analyze the JS bundle; check for Hermes bytecode.
- **Unity/IL2CPP** — Run `tools/il2cppdumper/Il2CppDumper.exe libil2cpp.so global-metadata.dat output/` then analyze with Ghidra using recovered symbols.
- **Packed** — Use `clsdumper` to dump DEX first, then proceed with static analysis.
- **Native Java/Kotlin** — Full static and dynamic analysis.
- **Heavy obfuscation** — Identify the obfuscator, try `simplify` first, then java-deobfuscator or threadtear.

### 3. Perform static analysis

#### 3a. Decompile the APK

```bash
# Primary decompilation with jadx
jadx -d workspace/output/$PKG --deobf --show-bad-code $APK

# Resources and smali with apktool
apktool d -o workspace/output/$PKG-smali $APK
```

If the app was packed and clsdumper was used in step 2, decompile the dumped DEX instead.

#### 3b. Analyze the manifest

Read `AndroidManifest.xml` and examine:
- **Permissions**: List all, flag dangerous ones, check for custom permissions.
- **Exported components**: Activities, Services, Receivers, Providers with `exported="true"` or intent-filters (implicit export).
- **Security flags**: `debuggable`, `allowBackup`, `usesCleartextTraffic`, `networkSecurityConfig`.
- **Deep links**: `<intent-filter>` with `android.intent.action.VIEW` and `<data>` elements.
- **SDK versions**: Security implications of targetSdkVersion and minSdkVersion.

#### 3c. Scan for secrets

```bash
# Fast APK-level scan
apkleaks -f $APK --json -o workspace/reports/$PKG-secrets.json

# Deep scan on decompiled source (800+ secret types, validates if live)
trufflehog filesystem workspace/output/$PKG/ --json
```

Search the decompiled source for API keys, hardcoded credentials, Firebase configs, and cloud service keys. For every secret found, determine its scope and impact. Check trufflehog output for verified (live) credentials.

#### 3d. Map API endpoints

Find all network endpoints in the decompiled source:
- Retrofit interfaces (annotations: `@GET`, `@POST`, `@PUT`, `@DELETE`, `@PATCH`)
- OkHttp interceptors and base URLs
- URL constants in strings and resources
- WebSocket endpoints

Build an endpoint table: Method | Path | Auth Required | Request Model | Response Model.

#### 3e. Audit security patterns

Walk through these categories:
- **Cryptography**: Weak algorithms, hardcoded keys, predictable IVs.
- **WebView**: JavaScript enabled with interface exposure.
- **Data storage**: SharedPrefs, SQLite, files — identify what is sensitive.
- **IPC**: Exported components without permission guards.
- **Logging**: Sensitive data in `Log` calls.

### 4. Perform dynamic analysis (if a device is connected)

Check for a connected device with `adb devices`. Only proceed if a device is available.

```bash
# If the app detects Frida (crashes on attach), use phantom-frida:
# Read tools/phantom-frida/build-info.json for <NAME> and <PORT>
# adb push tools/phantom-frida/<NAME>-server /data/local/tmp/<NAME>-server
# adb shell chmod 755 /data/local/tmp/<NAME>-server && adb shell /data/local/tmp/<NAME>-server -D &
# adb forward tcp:<PORT> tcp:<PORT>
# Then use: frida -H 127.0.0.1:<PORT> instead of frida -U

# Check root detection
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/root-bypass.js

# Monitor crypto operations (reveals actual keys and algorithms in use)
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/crypto-tracer.js

# Monitor SharedPreferences (reveals actual stored data)
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/shared-prefs-monitor.js

# Check stored data on device
adb shell run-as $PKG ls shared_prefs/
adb shell run-as $PKG ls databases/
```

Refer to the Frida scripts at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for additional hooking capabilities.

### 5. Generate the security report

Save the report to `workspace/reports/$PKG-$(date +%Y-%m-%d).md`. The report must show the chain of reasoning, not just a list of findings. Each finding should explain WHY it matters and WHAT an attacker could do with it. Structure the report as:
- Executive summary
- Protection profile (framework, obfuscation, protections detected)
- Permissions analysis
- Exported component risks
- Secret and credential findings (with severity)
- API surface map
- Cryptographic weaknesses
- Data storage concerns
- Dynamic analysis results (if performed)
- Recommendations

Refer to `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/` for Python helper scripts, `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for Frida scripts, and `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/` for detailed analysis guides.
