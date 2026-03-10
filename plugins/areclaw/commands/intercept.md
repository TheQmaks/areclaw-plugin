---
allowed-tools: Bash, Read, Glob, Grep, Write, Edit
description: Smart traffic interception with SSL bypass strategy selection based on app protections
user-invocable: true
argument-hint: <package-name>
argument: package name of an app installed on the connected device (com.example.app)
---

# /intercept

Set up intelligent traffic interception for an Android application. This is not a one-size-fits-all proxy setup — it detects the app's SSL pinning and protection mechanisms and selects the correct bypass strategy automatically.

## Instructions

### 1. Analyze the app's network security configuration

Decompile the app's resources to inspect its network security posture:

```bash
apktool d -s -f -o /tmp/intercept_recon $APK
```

Read `res/xml/network_security_config.xml` and look for:
- `<domain-config cleartextTrafficPermitted="false">` — HTTPS only.
- `<pin-set>` — Certificate pinning configured.
- `<trust-anchors><certificates src="user"/>` — User CA trusted (easy to intercept).
- No config file — default behavior (user CA NOT trusted on Android 7+).

### 2. Detect the pinning implementation

```bash
grep -rn 'CertificatePinner\|TrustManager\|X509\|ssl_pinning\|NetworkSecurityConfig' workspace/output/$PKG/
```

Determine the pinning type:
- **None** — Simple proxy or Frida HTTP logger is enough.
- **OkHttp CertificatePinner** — `ssl-bypass.js` handles it.
- **Custom X509TrustManager** — `ssl-bypass.js` handles it.
- **Conscrypt/platform** — `ssl-bypass.js` handles it.
- **Native TLS (BoringSSL in .so)** — Need Interceptor hook on `SSL_CTX_set_verify`.
- **Flutter** — Need special Flutter SSL bypass.
- **React Native** — Patch `network_security_config` plus `ssl-bypass.js`.

### 3. Select and execute the interception strategy

Based on the reconnaissance in steps 1 and 2, choose one of these strategies:

**Strategy A — No Pinning:**
```bash
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

**Strategy B — Standard Pinning (OkHttp/TrustManager/Conscrypt):**
```bash
frida -U -f $PKG \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

**Strategy C — Heavy Pinning with Root Detection:**
```bash
frida -U -f $PKG \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/root-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

**Strategy C2 — App Detects Frida (crashes or shows security errors on attach):**

Signs: app crashes immediately on `frida -U`, "illegal instruction" error, "security check failed" message, or force-closes when Frida attaches. Use the phantom-frida stealth server:

```bash
# Read config
cat tools/phantom-frida/build-info.json
# -> {"name": "<NAME>", "port": <PORT>, ...}

# Deploy phantom-frida to device (if not already running)
adb push tools/phantom-frida/<NAME>-server /data/local/tmp/<NAME>-server
adb shell chmod 755 /data/local/tmp/<NAME>-server
adb shell /data/local/tmp/<NAME>-server -D &
adb forward tcp:<PORT> tcp:<PORT>

# Use -H instead of -U for the custom port
frida -H 127.0.0.1:<PORT> -f $PKG \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

**Strategy D — Native or Custom Pinning:**

Write a custom Frida script to hook the specific pinning implementation found in step 2. This may require hooking native functions in specific `.so` files.

**Strategy E — mitmproxy (for full request/response bodies):**
```bash
# Start mitmproxy and save traffic
mitmdump -w workspace/traffic/$PKG.flow --set stream_large_bodies=10m

# Configure device proxy
adb shell settings put global http_proxy <computer_ip>:8080

# Bypass pinning
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js
```

Frida scripts are located at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/`.

### 4. Navigate the app to generate traffic

```bash
# Automated navigation
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py snapshot

# Walk key flows: app startup, login/registration, main features, settings, profile
```

Spend adequate time on each screen. Some API calls happen on timers or scroll events.

### 5. Capture and save traffic

If using `http-logger.js`, output goes to the console. Capture it:

```bash
frida -U -f $PKG \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js \
  2>&1 | tee workspace/traffic/$PKG-raw.log

# Extract HTTP-LOG lines
grep '^\[HTTP-LOG\]' workspace/traffic/$PKG-raw.log | sed 's/^\[HTTP-LOG\] //' > workspace/traffic/$PKG-traffic.json
```

### 6. Generate output collections

**Postman collection (from Frida traffic):**
```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/traffic_to_collection.py frida workspace/traffic/$PKG-traffic.json \
  --name "$PKG API" \
  --output workspace/collections/$PKG.json
```

**OpenAPI spec (if mitmproxy was used in Strategy E):**
```bash
mitmproxy2swagger -i workspace/traffic/$PKG.flow -o workspace/collections/$PKG-api.yaml \
  -p https://api.example.com --examples
```

### 7. Clean up and report

```bash
# Remove device proxy if it was set
adb shell settings put global http_proxy :0
```

Report to the user:
- Interception strategy used and why.
- Number of unique endpoints discovered.
- Base URLs found.
- Authentication mechanism detected.
- Notable findings (interesting headers, tokens, unexpected calls).
- Paths to the traffic file and Postman collection.

Refer to `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/` for Python helpers and `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for Frida scripts.
