---
description: Comprehensive Android security analysis — from APK acquisition through static/dynamic analysis to OWASP-aligned security report. Decompile APKs, detect protections and obfuscators, scan for secrets and API keys, bypass SSL pinning and root detection with Frida, map API endpoints, assess OWASP Mobile Top 10, and generate findings reports. Use when the user wants to reverse engineer, pentest, audit, or security-assess any Android application.
trigger: analyze APK|android security|reverse engineer Android|decompile APK|frida|ssl pinning bypass|root bypass|OWASP mobile|android pentest|apk analysis|extract API endpoints|secret scanning|android audit|dynamic analysis|static analysis|intercept traffic|certificate pinning|android malware|smali|jadx|apktool|objection|security assessment|android reverse engineering|find API|android vulnerability
---

# Android Security Analysis

Comprehensive Android application security analysis combining static reverse engineering, dynamic instrumentation, secret scanning, API mapping, and OWASP Mobile Top 10 assessment. This skill chains acquisition, reconnaissance, static analysis, dynamic analysis, API documentation, security assessment, and report generation into a single structured workflow.

**Philosophy**: Think, don't checklist. Every finding is a lead — a hardcoded API key means check where it's used and what access it grants. An exported Activity means launch it and test for abuse. A weak cipher means trace where it's used and what it protects. Chain of reasoning: finding, implication, verification, report.

## Prerequisites

This skill requires a set of static and dynamic analysis tools. Run the dependency checker to verify the environment:

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/check-deps.sh
```

### Required Tools

| Tool | Purpose | Install Check |
|------|---------|---------------|
| Java JDK 17+ | Runtime for most tools | `java -version` |
| jadx | DEX-to-Java decompiler | `jadx --version` |
| apktool | APK disassembly (smali + resources) | `apktool --version` |
| adb | Android device interaction | `adb version` |
| frida + frida-tools | Dynamic instrumentation | `frida --version` |
| apkid | Protection/packer detection | `apkid --help` |
| apkleaks | APK secret/URL scanning | `pip show apkleaks` |

### Recommended Tools

| Tool | Purpose | Install Check |
|------|---------|---------------|
| trufflehog | Deep secret scanning (800+ types, validates live credentials) | `pip show trufflehog` |
| objection | Runtime exploration (Frida-based) | `objection --version` |
| Ghidra | Native .so binary analysis | Check `tools/ghidra/` |
| radare2 | CLI binary analysis | `r2 -v` |
| dex2jar | DEX-to-JAR conversion | `d2j-dex2jar.sh --version` |
| mitmproxy | Traffic interception | `mitmdump --version` |
| justapk | Multi-source APK downloader | `pip show justapk` |

If tools are missing, follow the installation guide at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/setup-guide.md`.

### Environment Setup

Before any analysis session, initialize the environment:

```bash
source ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/setup-env.sh
```

This configures PATH for all tools and sets `$ANDROID_RE_HOME`.

---

## Workflow

### Phase 1: Acquisition

Obtain the target APK. Set `$APK` to the APK file path and `$PKG` to the package name for all subsequent phases.

**Option A — Pull from a connected device (preserves exact installed version):**

```bash
# Find the APK path on device
adb shell pm path $PKG
# Pull it
adb pull <path> workspace/samples/
```

For split APKs (multiple base + config APKs), use apk.sh which handles them automatically:

```bash
bash tools/apk.sh/apk.sh pull $PKG
```

**Option B — Download from app stores (no device needed):**

```bash
justapk download $PKG -o workspace/samples/
```

justapk tries six sources in priority order: APK20, F-Droid, APKPure, APKMirror, Uptodown, APKCombo. To use a specific source:

```bash
justapk download $PKG -s apkpure -o workspace/samples/
```

**Option C — Direct APK path:**

If the user provides a file path, use it directly.

---

### Phase 2: Reconnaissance

**This phase determines the entire analysis strategy. Do not skip.**

#### Step 1: Protection Detection

```bash
apkid $APK
```

APKiD detects packers, obfuscators, anti-debug, and anti-VM. The output dictates tool selection.

#### Step 2: Inspect Contents

```bash
# Check native libraries
unzip -l $APK | grep '\.so' | head -30

# Check assets for framework indicators
unzip -l $APK | grep -iE 'flutter|react|index\.android\.bundle|il2cpp|global-metadata|xamarin'

# Quick manifest extraction
apktool d -s -f -o /tmp/apk_recon $APK
cat /tmp/apk_recon/AndroidManifest.xml
```

#### Step 3: Technology Decision Tree

Based on the indicators found, determine the technology stack and adapt the strategy:

| Indicator | Stack | Analysis Strategy |
|-----------|-------|-------------------|
| `libflutter.so` + `libapp.so` | **Flutter/Dart** | Dart snapshot in libapp.so. jadx won't help for Dart code. Use reFlutter for snapshot analysis. Java layer is minimal (platform channels only). Focus on network interception. For SSL bypass, hook BoringSSL in libflutter.so (see Phase 4). |
| `index.android.bundle` in assets | **React Native** | JS bundle is readable directly. Extract and beautify. If Hermes bytecode, use `hermes-dec` or `hbc-decompiler`. Bridge calls are visible. |
| `libil2cpp.so` + `global-metadata.dat` | **Unity/IL2CPP** | Run Il2CppDumper to recover type information. Generates dummy DLLs + Ghidra/IDA scripts for symbol restoration. Without this step, reversing Unity IL2CPP is nearly impossible. |
| `libxamarin*.so` | **Xamarin/.NET** | DLLs in `assemblies/` folder. Use ILSpy or dnSpy for C# decompilation. |
| Kotlin metadata annotations | **Native Kotlin** | jadx works well. Look for coroutines, Flow, sealed classes. Retrofit+OkHttp pattern likely. |
| Pure Java, no special libs | **Native Java** | Full static + dynamic analysis possible with jadx. |
| Many `a/b/c` classes | **ProGuard/R8** | Look for mapping.txt in APK. Use class member patterns and string constants to infer original names. |
| `libjiagu.so`, `libDexHelper.so` | **Packed (Chinese)** | 360/Tencent/Baidu packer. Use `clsdumper` to dump DEX from runtime first. |
| DexProtector signatures | **DexProtector** | String + class encryption. Skip static, go to runtime dump with `clsdumper`. |
| Encrypted DEX, stub loader | **Custom packer** | Identify loader, use `clsdumper` with appropriate strategy. May need manual Frida dump. |

#### Step 4: Obfuscation Identification

| Pattern | Obfuscator | Deobfuscation Tool |
|---------|------------|-------------------|
| `ZKM` in strings, control flow mangling | Zelix KlassMaster | java-deobfuscator (`-transformer zelix.StringEncryptionTransformer`) |
| Stringer encrypted strings | Stringer | java-deobfuscator (`-transformer stringer.StringDecryptionTransformer`) |
| Allatori string encryption | Allatori | java-deobfuscator (`-transformer allatori.StringEncryptionTransformer`) |
| DashO control flow | DashO | java-deobfuscator (DashO transformers) |
| Heavy flow + string encryption | Mixed | threadtear (string decryption, flow, reflection removal) |
| Number + string obfuscation | Custom | narumii Deobfuscator |

For virtual-execution deobfuscation (resolves string encryption, reflection, dead code):

```bash
java -jar tools/simplify/simplify.jar -i $APK -o deobfuscated.apk
# Process specific classes only:
java -jar tools/simplify/simplify.jar -i $APK -o clean.apk --include "com.target.*"
```

---

### Phase 3: Static Analysis

#### 3a. Decompilation

```bash
# Primary: jadx (DEX to Java)
jadx -d workspace/output/$PKG --deobf --show-bad-code $APK

# Secondary: apktool (APK to smali + resources, needed for patching)
apktool d -o workspace/output/$PKG-smali $APK
```

If the app is packed and `clsdumper` was used in Phase 2 to dump DEX, decompile the dumped DEX instead of the original APK.

For additional decompilation quality on complex Java:

```bash
# DEX to JAR, then Fernflower/Vineflower for better output on lambdas/generics
d2j-dex2jar.sh $APK -o workspace/output/$PKG.jar
```

#### 3b. Manifest Analysis

Read `AndroidManifest.xml` from the decompiled output and analyze:

- **Permissions**: List all, flag dangerous ones (`READ_CONTACTS`, `READ_SMS`, `CAMERA`, `ACCESS_FINE_LOCATION`, `RECORD_AUDIO`, etc.), check for custom permissions
- **Exported components**: Activities, Services, Receivers, Providers with `exported="true"` or intent-filters (implicit export pre-API-31). These are attack surface.
- **Security flags**: `android:debuggable`, `android:allowBackup`, `android:usesCleartextTraffic`, `android:networkSecurityConfig`
- **Deep links**: `<intent-filter>` with `android.intent.action.VIEW` and `<data>` elements (scheme, host, pathPrefix)
- **Target/Min SDK**: Security implications of SDK version targeting
- **Application class**: `android:name` on `<application>` tag -- initialization happens here

#### 3c. Secret Scanning

Use a two-tool approach for comprehensive coverage:

```bash
# Tool 1: apkleaks -- fast APK-level scan for URLs, API keys, secrets
apkleaks -f $APK --json -o workspace/reports/$PKG-secrets.json

# Tool 2: trufflehog -- deep scan on decompiled source, 800+ secret types
# Critical advantage: validates credentials against actual APIs to confirm if live
trufflehog filesystem workspace/output/$PKG/ --json
```

Then search decompiled source with targeted patterns. See `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/search-patterns.md` for the complete pattern library. Key patterns below:

**API Keys (specific regexes):**
```
AIza[0-9A-Za-z\-_]{35}                                    # Google API key
AKIA[0-9A-Z]{16}                                           # AWS Access Key
sk-[a-z0-9]{48}                                            # OpenAI
sk_live_[a-zA-Z0-9]{24,}                                   # Stripe secret key
rk_live_[0-9a-zA-Z]{24,}                                   # Stripe restricted key
ghp_[a-zA-Z0-9]{36}                                        # GitHub PAT
xox[bpsar]-[a-zA-Z0-9-]+                                   # Slack token (generic)
xox[bpsar]-[0-9]{10,12}-[0-9]{10,12}-[a-zA-Z0-9]{24}      # Slack token (specific)
SG\.[a-zA-Z0-9_-]{22}\.[a-zA-Z0-9_-]{43}                  # SendGrid
AAAA[A-Za-z0-9_-]{7}:[A-Za-z0-9_-]{140}                   # Firebase Server Key (FCM)
[0-9]+-[a-z0-9]{32}\.apps\.googleusercontent\.com          # Google OAuth Client ID
AIzaSy[0-9A-Za-z\-_]{33}                                   # Firebase API key
eyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+                      # JWT tokens
```

**Private keys and connection strings:**
```
-----BEGIN (RSA |EC |DSA |)PRIVATE KEY-----
mongodb://|postgres://|mysql://|redis://|amqp://|jdbc:
```

**For every secret found**: determine scope and impact. If trufflehog marks a credential as verified, it is confirmed live. Check what access the key grants and what data it exposes.

#### 3d. API Endpoint Mapping

Search for all network communication patterns:

**Retrofit endpoints:**
```bash
grep -rn '@GET\|@POST\|@PUT\|@DELETE\|@PATCH\|@HEAD\|@HTTP' workspace/output/$PKG/
```

**Base URLs:**
```bash
grep -rn 'Retrofit\.Builder\|\.baseUrl(\|BASE_URL\|API_URL\|SERVER_URL\|ENDPOINT\|api_host' workspace/output/$PKG/
```

**Direct HTTP, WebSocket, GraphQL, gRPC:**
```bash
grep -rn 'HttpURLConnection\|OkHttpClient\|Volley\.newRequestQueue\|WebView\.loadUrl' workspace/output/$PKG/
grep -rn 'WebSocket\|ws://\|wss://\|OkHttpClient.*newWebSocket' workspace/output/$PKG/
grep -rn '/graphql\|query\s*{\|mutation\s*{\|__schema\|introspection' workspace/output/$PKG/
grep -rn 'ManagedChannel\|ManagedChannelBuilder\|\.grpc\.\|protobuf\|\.proto' workspace/output/$PKG/
```

**Firebase configuration:**
```bash
grep -rn 'firebase\|firebaseio\.com\|databaseURL\|storageBucket\|projectId' workspace/output/$PKG/
```

Build an endpoint table: **Method | Path | Auth Required | Request Model | Response Model | Called From**

For each discovered endpoint, read the surrounding source to extract path parameters, query parameters, request body structure, headers (especially authentication), and response type.

#### 3e. Code Security Audit

Search both jadx output AND smali for security-sensitive patterns. The full pattern library is at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/search-patterns.md`.

**Cryptography (weak patterns -- high confidence):**
```
Cipher\.getInstance\("AES"\)           # No mode = defaults to ECB (insecure)
IvParameterSpec\(.*new byte            # Hardcoded IV
new Random\(\)                         # java.util.Random for crypto
checkServerTrusted.*\{\s*\}            # Empty trust manager (accepts all certs)
onReceivedSslError.*proceed            # WebView MITM vulnerability
ECB|DES|DESede|RC4|MD5|SHA1(?![\d])    # Weak algorithms
```

**Data storage:**
```
getSharedPreferences|SharedPreferences|\.edit\(\)|putString|getString
SQLiteDatabase|SQLiteOpenHelper|Room|@Database|@Entity
openFileOutput|openFileInput|getExternalStorage|getFilesDir
Environment\.getExternalStorageDirectory
KeyStore\.getInstance|AndroidKeyStore
```

**WebView risks:**
```
setJavaScriptEnabled|addJavascriptInterface|setAllowFileAccess
setAllowUniversalAccessFromFileURLs|setAllowFileAccessFromFileURLs
evaluateJavascript|loadUrl\(.*get|intent|extra|param|query|uri
```

**IPC attack surface:**
```
exported="true"|android:permission=|ContentProvider|BroadcastReceiver
bindService|startService|sendBroadcast
```

**Anti-analysis detection (informational):**
```
su|/system/xbin/su|isRooted|RootBeer|SafetyNet
frida|xposed|substrate|/proc/self/maps|tcp.*27042
isDebuggerConnected|TracerPid|ptrace
DexClassLoader|InMemoryDexClassLoader|Class\.forName\(.*var
Runtime\.getRuntime\(\)\.exec|ProcessBuilder
```

**Logging (data leakage):**
```
Log\.d|Log\.e|Log\.i|Log\.v|Log\.w|System\.out\.print
```

---

### Phase 4: Dynamic Analysis

Only proceed if a device or emulator is available (`adb devices` shows a connected device). This phase uses Frida for runtime instrumentation.

Frida scripts are located at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/`. See `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/frida-reference.md` for the complete script reference.

#### 4a. Interception Strategy Selection

Choose the Frida connection method based on the app's protections detected in Phase 2:

| App Protection Level | Strategy |
|---------------------|----------|
| No anti-Frida | Standard: `frida -U -f $PKG -l script.js` |
| Basic anti-Frida (port/maps check) | phantom-frida stealth server (read `tools/phantom-frida/build-info.json` for name and port): deploy server, `frida -H 127.0.0.1:<PORT> -f $PKG -l script.js` |
| Advanced anti-Frida | phantom-frida + `anti-frida-bypass.js` loaded FIRST before other scripts |
| phantom-frida still detected | ajeossida fallback: `pip install frida==16.5.7 frida-tools==12.5.1`, deploy ajeossida-server to device, use `frida -U` |
| Extreme RASP (all Frida blocked) | Frida Gadget injection: `bash tools/apk.sh/apk.sh patch $APK --arch arm64`, then install patched APK |
| Frida Gadget also blocked | Smali patching (see Advanced Techniques below) |

**phantom-frida deployment:**

```bash
# Read build-info.json for current server name and port
cat tools/phantom-frida/build-info.json
# Deploy to device
adb push tools/phantom-frida/<NAME>-server /data/local/tmp/<NAME>-server
adb shell chmod 755 /data/local/tmp/<NAME>-server
adb shell /data/local/tmp/<NAME>-server -D &
adb forward tcp:<PORT> tcp:<PORT>
# Connect
frida -H 127.0.0.1:<PORT> -f $PKG -l script.js
```

#### 4b. SSL Pinning Bypass

Required to intercept HTTPS traffic. The bypass script handles multiple pinning implementations:

```bash
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js
```

This covers: TrustManager, OkHttp CertificatePinner, Conscrypt, TrustKit, and WebView SSL errors.

**For Flutter/Cronet (BoringSSL) apps**, standard bypass won't work. Use the native BoringSSL hook:

```javascript
// Hook ssl_crypto_x509 / session_verify_cert_chain in libflutter.so or libcronet.so
var mod = Process.findModuleByName("libflutter.so") || Process.findModuleByName("libcronet.so");
if (mod) {
    mod.enumerateExports().forEach(function(exp) {
        if (exp.name.indexOf("ssl_crypto_x509") !== -1 ||
            exp.name.indexOf("session_verify_cert_chain") !== -1) {
            Interceptor.attach(exp.address, { onLeave: function(r) { r.replace(0x1); } });
        }
    });
}
// Also hook SSL_set_custom_verify (newer Flutter strips named exports)
var fn = Module.findExportByName(null, "SSL_set_custom_verify");
if (fn) Interceptor.attach(fn, {
    onEnter: function(args) {
        args[2] = new NativeCallback(function(){return 0;},'int',['pointer','pointer']);
    }
});
```

**For React Native apps**: Hook `TLSSocketModule` or patch `network_security_config.xml`.

#### 4c. Root Detection Bypass

```bash
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/root-bypass.js
```

Bypasses: su binary checks, Build.TAGS, RootBeer library, SafetyNet, native fopen checks.

#### 4d. HTTP Traffic Logging

```bash
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

Logs OkHttp, HttpURLConnection, and Volley traffic as JSON to stdout. Save output to `workspace/traffic/$PKG-traffic.json`.

#### 4e. Crypto Operations Tracing

```bash
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/crypto-tracer.js
```

Captures: Cipher operations (algorithm, mode, key, IV), MessageDigest, MAC, SecretKeySpec, KeyGenerator usage. Reveals actual algorithms and key material at runtime.

#### 4f. Data Storage Monitoring

```bash
# SharedPreferences read/write monitoring
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/shared-prefs-monitor.js

# Check actual stored data on device
adb shell run-as $PKG ls shared_prefs/
adb shell run-as $PKG ls databases/
```

#### 4g. Additional Frida Scripts

| Script | Purpose | When to Use |
|--------|---------|-------------|
| `api-tracer.js` | Retrofit interface discovery (annotations, paths, params) | Supplement static API mapping |
| `enum-classes.js` | Enumerate loaded classes (filters framework) | Packed apps where static analysis is limited |
| `intent-monitor.js` | Monitor Activity/Broadcast/Service intents | IPC analysis |
| `hook-template.js` | Universal method hook (configure class+method) | Custom investigation |
| `anti-frida-bypass.js` | Multi-layer anti-Frida bypass (maps, ports, strings, threads, ptrace) | **Load FIRST** before other scripts when anti-Frida is detected |
| `stalker-tracer.js` | Native function tracing via Stalker (ARM64, instruction-level) | Native library analysis |
| `stacktrace-helper.js` | Cross-thread stack trace linking (Thread, Executor, Handler, Coroutines) | Tracing async operations |
| `dex-loader-monitor.js` | Runtime DEX/SO loading detection + auto-dump | Packed or dynamically loading apps |
| `reflection-tracer.js` | Defeat reflection obfuscation (Class.forName, Method.invoke) | Reflection-heavy obfuscated code |
| `webview-interceptor.js` | WebView JS bridge monitoring, URL loading, settings audit | Hybrid apps |

#### 4h. Device Data Inspection

```bash
# Filtered logcat (look for sensitive data leakage)
adb logcat --pid=$(adb shell pidof $PKG) | grep -iE "token|bearer|password|session|eyJ[A-Za-z0-9]|api[_-]key|secret|auth"

# SharedPreferences content
adb shell run-as $PKG cat shared_prefs/*.xml

# SQLite databases
adb shell run-as $PKG sqlite3 databases/*.db ".tables"

# File listing
adb shell run-as $PKG ls -la /data/data/$PKG/
```

#### 4i. Content Provider Testing

```bash
# Discover providers
adb shell dumpsys activity providers | grep -B2 "$PKG"

# Query with projection
adb shell content query --uri "content://$PKG.provider/users" --projection "_id:name:email"

# Path traversal test
adb shell content read --uri "content://$PKG.provider/../../../../etc/hosts"

# SQL injection test
adb shell content query --uri "content://$PKG.provider/users" --where "1=1) OR 1=1--"
```

---

### Phase 5: API Documentation

Consolidate all API endpoints discovered in Phases 3 and 4 into structured documentation.

**Document each endpoint:**

```markdown
### `METHOD /path`

- **Source**: `com.example.api.ApiService` (ApiService.java:42)
- **Base URL**: `https://api.example.com/v1`
- **Path params**: `id` (String)
- **Query params**: `page` (int), `limit` (int)
- **Headers**: `Authorization: Bearer <token>`
- **Request body**: `{ "email": "string", "password": "string" }`
- **Response**: `ApiResponse<User>`
- **Called from**: `LoginActivity -> LoginViewModel -> UserRepository -> ApiService`
```

**Generate Postman collection from captured traffic:**

```bash
# From Frida HTTP logger output
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/traffic_to_collection.py frida workspace/traffic/$PKG-traffic.json \
  --name "$PKG API" \
  --output workspace/collections/$PKG.json

# From mitmproxy capture
mitmproxy2swagger -i workspace/traffic/capture.flow -o workspace/collections/$PKG-api.yaml -p https://api.example.com --examples
```

**Firebase security audit** (if Firebase config was found):

```bash
# Test unauthenticated Realtime Database access
curl https://<project-id>.firebaseio.com/.json

# Test unauthenticated Firestore access
curl "https://firestore.googleapis.com/v1/projects/<project-id>/databases/(default)/documents/users"
```

Save API documentation to `workspace/collections/$PKG.json` or `workspace/collections/$PKG-api.yaml`.

---

### Phase 6: Security Assessment

Evaluate findings against the OWASP Mobile Top 10. Reference documents:
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/owasp-checklist.md` — Detailed M1–M10 checklist with tools and commands
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/mastg-mapping.md` — OWASP MASTG test case IDs mapped to areclaw coverage
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/mitre-attack-mapping.md` — MITRE ATT&CK Mobile technique coverage matrix

#### M1: Improper Credential Usage
- [ ] Hardcoded API keys, passwords, tokens in source or resources
- [ ] Credentials in SharedPreferences/SQLite without encryption
- [ ] API keys with excessive permissions
- **Verify**: Extract key, test scope with API calls

#### M2: Inadequate Supply Chain Security
- [ ] Outdated libraries with known CVEs (check versions in gradle/pom)
- [ ] Third-party SDKs with excessive data collection
- **Verify**: Check dependency versions against CVE databases

#### M3: Insecure Authentication/Authorization
- [ ] Client-side auth checks without server validation
- [ ] Weak session management (predictable tokens, no expiry)
- [ ] Missing certificate pinning
- **Verify**: Modify requests with intercepted tokens, test access control

#### M4: Insufficient Input/Output Validation
- [ ] SQL injection via Content Providers
- [ ] JavaScript injection via WebView
- [ ] Path traversal in file operations
- **Verify**: Craft malicious inputs, test Content Provider URIs

#### M5: Insecure Communication
- [ ] HTTP cleartext traffic allowed (`usesCleartextTraffic="true"`)
- [ ] Custom TrustManagers that accept all certificates
- [ ] Missing or weak certificate pinning
- **Verify**: Check `network_security_config.xml`, test with proxy

#### M6: Inadequate Privacy Controls
- [ ] PII sent to analytics without consent
- [ ] Excessive data in logs
- [ ] Device identifiers collected unnecessarily
- **Verify**: Monitor traffic for PII, check logcat output

#### M7: Insufficient Binary Protections
- [ ] `android:debuggable="true"` in production
- [ ] No code obfuscation
- [ ] No root/emulator detection
- [ ] No integrity checks
- [ ] Play Integrity API: DEVICE verdict bypassable; STRONG verdict requires TEE
- **Verify**: Check manifest, attempt debugging, test root bypass

#### M8: Security Misconfiguration
- [ ] Exported components without permissions
- [ ] `android:allowBackup="true"`
- [ ] Cleartext traffic permitted
- [ ] Debug mode in production
- **Verify**: Check manifest flags, test exported components with adb

#### M9: Insecure Data Storage
- [ ] Plaintext credentials in SharedPreferences
- [ ] Unencrypted SQLite databases with sensitive data
- [ ] Sensitive files on external storage (world-readable)
- [ ] Cleartext in app cache
- **Verify**: Pull files from device, inspect databases

#### M10: Insufficient Cryptography
- [ ] ECB mode, DES, weak hashing (MD5/SHA1 for security)
- [ ] Hardcoded encryption keys/IVs
- [ ] `java.util.Random` for security purposes
- **Verify**: Use `crypto-tracer.js` to capture keys and algorithms at runtime

**Risk ratings**: Critical / High / Medium / Low / Informational. Each finding must include evidence, impact assessment, and (where possible) a proof of concept.

---

### Phase 7: Report Generation

Generate the final report at `workspace/reports/$PKG-<YYYY-MM-DD>.md`.

**Report structure:**

```markdown
# Security Analysis: <App Name> (<package.name>)
**Date**: YYYY-MM-DD
**Version**: X.Y.Z (versionCode)
**Analyst**: Android Security Analysis

## Executive Summary
<2-3 sentences: what the app does, key findings, overall risk level>

## Technology Stack
- **Framework**: Native Java/Kotlin | Flutter | React Native | Unity | Xamarin
- **Architecture**: <patterns: MVVM, MVP, Clean Architecture>
- **Network**: OkHttp/Retrofit | Volley | Custom | Cronet
- **Protection**: <obfuscator> | <packer> | <root detection> | <pinning>
- **Min SDK**: X / Target SDK: Y

## Manifest Analysis
### Permissions
<list with risk assessment>
### Exported Components
<activities, services, receivers, providers with attack surface notes>
### Network Security Config
<cleartext policy, pinning config, trusted CAs>

## API Endpoints
| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | /api/v1/... | Bearer | ... |

### Base URLs
<list of servers the app communicates with>
### Authentication Flow
<login -> token -> refresh cycle>

## Security Findings

### Critical
<finding with evidence, impact, PoC>
### High
...
### Medium
...
### Low / Informational
...

## Data Storage Analysis
- SharedPreferences: <what's stored, encrypted?>
- SQLite: <databases, sensitive data?>
- Files: <internal/external, sensitive content?>
- Keystore: <usage of Android Keystore?>

## Network Security
- SSL Pinning: <present? type? bypassable?>
- Certificate validation: <proper? custom TrustManager?>
- Cleartext: <allowed?>
- Sensitive data in transit: <tokens, PII visible?>

## Recommendations
<prioritized list of fixes>
```

The report must show chain of reasoning, not just findings. Each finding should explain WHY it matters and WHAT an attacker could do with it.

---

## Advanced Techniques

### Packed App Analysis

If APKiD detects a packer or DEX is encrypted:

```bash
# Step 1: Try clsdumper (9 dump strategies)
clsdumper -p $PKG -o workspace/output/

# Step 2: If fails, manual Frida DEX dump
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/dex-loader-monitor.js
```

Packer-specific notes:
- **jiagu (360/Tencent/Baidu)**: clsdumper usually works
- **ijiami**: Detects auto-unpackers -- use Frida-only approach. Avoid paths: `/data/fart`, `/data/local/tmp/unpacker.config`, `top.niunaijun.blackdex`
- **DexProtector**: Skip static analysis, go straight to runtime hooks

### RASP Bypass (Crash-and-Trace Method)

When facing unknown commercial protection (DexGuard, Promon, Arxan):

1. Strip the protection .so files from APK
2. Repackage and install -- the app will crash
3. Read logcat -- stack trace reveals which Java methods called into the native protection
4. Create smali stubs that return safe values for those methods

```bash
# Find protection libraries
unzip -l $APK | grep -E '\.so$' | grep -vi 'flutter\|unity\|react'
# Decompile, remove .so, rebuild
apktool d $APK -o app_decoded
rm app_decoded/lib/arm64-v8a/libprotection.so
apktool b app_decoded -o patched.apk
java -jar tools/uber-apk-signer/uber-apk-signer.jar -a patched.apk
adb install patched-aligned-debugSigned.apk
adb logcat --pid=$(adb shell pidof $PKG) | grep -i "exception\|error\|fatal"
```

### Smali Patching (When Frida is Fully Blocked)

```bash
# Decompile to smali
apktool d $APK -o app_smali
# Edit smali files (see patterns below)
# Rebuild and sign
apktool b app_smali -o patched.apk
zipalign -v 4 patched.apk patched-aligned.apk
java -jar tools/uber-apk-signer/uber-apk-signer.jar -a patched-aligned.apk
adb install patched-aligned-debugSigned.apk
```

**Common smali patches:**

```smali
# Return true (bypass boolean check)
.method public isSecurityCheckPassed()Z
    .locals 1
    const/4 v0, 0x1
    return v0
.end method

# Return false (disable root detection)
.method public isRooted()Z
    .locals 1
    const/4 v0, 0x0
    return v0
.end method

# Kill a method (disable telemetry/anti-tampering)
.method public sendTamperReport(Ljava/lang/String;)V
    .locals 0
    return-void
.end method

# Inject logging (trace obfuscated values)
const-string v1, "REVERSE"
invoke-static {v1, v0}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I
```

### Native Library Analysis

**JNI Registration Capture** (when apps use RegisterNatives and function names don't appear in symbol table):

```javascript
Java.perform(function() {
    var env = Java.vm.getEnv();
    var RegisterNatives = env.handle.readPointer().add(215 * Process.pointerSize).readPointer();
    Interceptor.attach(RegisterNatives, {
        onEnter: function(args) {
            var methods = args[1], count = args[2].toInt32();
            for (var i = 0; i < count; i++) {
                var off = i * (3 * Process.pointerSize);
                var name = methods.add(off).readPointer().readUtf8String();
                var sig = methods.add(off + Process.pointerSize).readPointer().readUtf8String();
                var fn = methods.add(off + 2 * Process.pointerSize).readPointer();
                var mod = Process.findModuleByAddress(fn);
                console.log("[JNI] " + name + sig + " -> " +
                    (mod ? mod.name + "!0x" + fn.sub(mod.base).toString(16) : fn));
            }
        }
    });
});
```

For static native analysis, use Ghidra headless mode or radare2. See `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/tool-reference.md` for full tool usage.

### Deep Link and WebView Exploitation

**Host validation bypass** (common developer mistake using `endsWith`):

```bash
# endsWith("trusted.com") passes for attacker.com/?trusted.com
adb shell am start -W -a android.intent.action.VIEW \
  -d "scheme://host/webview?url=attacker.com/?trusted.com"
```

**What to check:**
- `android:scheme=` + `android:host=` in manifest -- test with malicious URLs
- WebView `loadUrl()` with intent extras -- can you inject arbitrary URLs?
- JavaScript bridge (`addJavascriptInterface`) + controllable URL = full compromise
- `setAllowUniversalAccessFromFileURLs(true)` + `file://` scheme = local file theft

**FileProvider path traversal:**
```xml
<!-- Dangerous: grants access to entire filesystem -->
<root-path name="root" path="/" />
```
Test: `adb shell content read --uri "content://<authority>/root/data/data/$PKG/shared_prefs/auth.xml"`

### Protocol Reverse Engineering

**Protobuf without schema:**
```bash
protoc --decode_raw < captured.bin
# Or with blackboxprotobuf:
python3 -c "import blackboxprotobuf,sys; msg,td=blackboxprotobuf.decode_message(open(sys.argv[1],'rb').read()); print(msg)" data.bin
```

**gRPC interception:**
```javascript
var ClientCalls = Java.use("io.grpc.stub.ClientCalls");
ClientCalls.blockingUnaryCall.implementation = function(ch, method, opts, req) {
    console.log("[gRPC] " + method.getFullMethodName());
    console.log("[gRPC] Req: " + req.toString());
    var resp = this.blockingUnaryCall(ch, method, opts, req);
    console.log("[gRPC] Resp: " + resp.toString());
    return resp;
};
```

**Force QUIC downgrade** (to make traffic interceptable via TCP proxy):
```bash
adb shell su -c "iptables -A OUTPUT -p udp --dport 443 -j DROP"
```

### OkHttp Interceptor Chain Analysis

For apps with request signing or encryption, inspect at each stage of the interceptor chain to find where auth tokens, HMAC signatures, and encryption are applied:

```javascript
Java.perform(function() {
    var Chain = Java.use("okhttp3.internal.http.RealInterceptorChain");
    Chain.proceed.overloads.forEach(function(overload) {
        overload.implementation = function(request) {
            var idx = this.index ? this.index().value : '?';
            console.log("[OkHttp Chain #" + idx + "] " + request.method() + " " + request.url());
            var h = request.headers();
            for (var i = 0; i < h.size(); i++)
                console.log("  " + h.name(i) + ": " + h.value(i));
            return overload.apply(this, arguments);
        };
    });
});
```

### Transparent Proxy (Rooted Device)

Redirect all app traffic without per-app proxy configuration:
```bash
adb shell su -c "iptables -t nat -A OUTPUT -p tcp --dport 443 -j REDIRECT --to-port 8443"
adb shell su -c "iptables -t nat -A OUTPUT -p tcp --dport 80 -j REDIRECT --to-port 8080"
# Clean up: replace -A with -D
```

### Heap Search for Live Credentials

```javascript
Java.choose("com.target.app.models.User", {
    onMatch: function(instance) {
        console.log("Token: " + instance.authToken.value);
        console.log("Email: " + instance.email.value);
    },
    onComplete: function() {}
});
```

---

## Objection Quick Commands

| Command | Description |
|---------|-------------|
| `android root disable --quiet` | Bypass root detection silently |
| `android sslpinning disable --quiet` | Auto-bypass basic SSL pinning |
| `android hooking set return_value <method> true` | Force method return value |
| `android intent launch_activity <name>` | Launch hidden/non-exported activities |
| `android hooking list classes` | List all loaded classes |
| `android hooking search classes <query>` | Search classes by name |
| `android hooking watch class <class>` | Monitor all method calls |
| `android keystore list` | Dump Android Keystore entries |
| `android clipboard monitor` | Monitor clipboard changes |
| `memory dump all <output>` | Dump entire process memory |

---

## Output

At the end of the workflow, deliver:

1. **Decompiled source** in `workspace/output/$PKG/`
2. **Security report** at `workspace/reports/$PKG-<date>.md` with OWASP assessment and prioritized findings
3. **API documentation** with all discovered endpoints, authentication flows, and base URLs
4. **Postman collection** (if traffic was captured) at `workspace/collections/$PKG.json`
5. **Secrets report** at `workspace/reports/$PKG-secrets.json`

---

## References

- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/setup-guide.md` -- Installing all required and optional tools
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/tool-reference.md` -- Complete tool reference with CLI options and usage examples
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/frida-reference.md` -- All 15 Frida scripts with descriptions, parameters, and usage
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/search-patterns.md` -- Full regex pattern library for API, auth, crypto, storage, WebView, IPC, and anti-analysis detection
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/references/owasp-checklist.md` -- OWASP Mobile Top 10 detailed checklist with verification steps
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/*.js` -- Frida instrumentation scripts
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/*.py` -- Python automation tools (UI explorer, traffic converter, update checker)
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/setup-env.sh` -- Environment setup script
- `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/check-deps.sh` -- Dependency verification script
