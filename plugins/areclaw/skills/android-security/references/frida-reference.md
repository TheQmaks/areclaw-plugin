# Frida Reference: Scripts, Techniques, and Advanced Patterns

Complete reference for all 15 Frida scripts, advanced hooking techniques, anti-detection bypass strategies, and protocol interception patterns.

All scripts are located at `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/`.

---

## Script Reference

### ssl-bypass.js

**Purpose:** Bypass SSL/TLS certificate pinning across multiple libraries.

**Bypasses:** TrustManager, OkHttp CertificatePinner, Conscrypt, TrustKit, WebView SSL errors.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js
```

Use this as the first script when intercepting HTTPS traffic. Combine with `http-logger.js` for full traffic visibility.

### root-bypass.js

**Purpose:** Bypass root detection checks.

**Bypasses:** su binary checks, Build.TAGS, RootBeer library, SafetyNet attestation, native fopen checks for root indicators.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/root-bypass.js
```

### http-logger.js

**Purpose:** Log all HTTP/HTTPS traffic to stdout in JSON format.

**Hooks:** OkHttp, HttpURLConnection, Volley request/response interceptors.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

Output format is JSON, making it easy to pipe to files or parse programmatically. Captures: method, URL, headers, request body, response code, response body.

### api-tracer.js

**Purpose:** Discover Retrofit API interfaces automatically.

**Hooks:** Retrofit annotation processing to extract HTTP method annotations (@GET, @POST, etc.), path parameters, query parameters, and request/response types.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/api-tracer.js
```

### enum-classes.js

**Purpose:** Enumerate all loaded classes in the application process.

**Behavior:** Filters out Android framework classes to expose only application-specific classes. Useful for understanding app structure and finding interesting targets.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/enum-classes.js
```

### crypto-tracer.js

**Purpose:** Log all cryptographic operations with keys, IVs, algorithms, and data.

**Hooks:** Cipher.init, Cipher.doFinal, MessageDigest.digest, Mac.init, SecretKeySpec constructor, IvParameterSpec constructor.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/crypto-tracer.js
```

Captures: algorithm name, mode (encrypt/decrypt), key bytes (hex), IV bytes (hex), input and output data. Essential for understanding custom encryption schemes.

### shared-prefs-monitor.js

**Purpose:** Monitor all SharedPreferences reads and writes in real-time.

**Hooks:** SharedPreferences.getString, putString, getInt, putInt, and all other get/put variants plus commit/apply.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/shared-prefs-monitor.js
```

Reveals what data the app stores locally, including tokens, user preferences, feature flags, and cached credentials.

### intent-monitor.js

**Purpose:** Monitor all Intent-based IPC communication.

**Hooks:** Activity.startActivity, sendBroadcast, startService, PendingIntent creation. Logs intent action, data URI, extras, component, and flags.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/intent-monitor.js
```

### hook-template.js

**Purpose:** Universal method hook template. Edit the TARGET_CLASS and TARGET_METHOD variables to hook any Java method.

```bash
# Edit the script first to set your target
# TARGET_CLASS = "com.example.app.SomeClass"
# TARGET_METHOD = "someMethod"
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/hook-template.js
```

### anti-frida-bypass.js

**Purpose:** Multi-layer anti-Frida detection bypass. **Load FIRST before any other scripts.**

**Bypasses:**
- `/proc/self/maps` scanning (filters fgets results to hide Frida entries)
- Port 27042 scanning
- String comparison checks for "frida", "xposed", "substrate"
- Thread name enumeration
- ptrace self-attach detection
- Certificate Transparency bypass

```bash
# Load FIRST, then other scripts
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/anti-frida-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

### stalker-tracer.js

**Purpose:** Native instruction-level tracing via Frida Stalker. Traces ARM64 instructions including syscalls (SVC) and function calls.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/stalker-tracer.js
```

Use for understanding native code flow when source-level hooking is insufficient. High overhead — use on specific functions, not the entire process.

### stacktrace-helper.js

**Purpose:** Cross-thread stack trace linking. Solves the problem of losing stack traces when execution crosses thread boundaries.

**Hooks:** Thread creation, ExecutorService.execute, Handler.post, AsyncTask.execute, Kotlin Coroutine dispatchers.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/stacktrace-helper.js
```

Essential for answering: "Who initiated this network request?" when it was dispatched via ExecutorService, or "What triggered this crypto operation?" when Cipher.doFinal runs on a background thread.

### dex-loader-monitor.js

**Purpose:** Detect and auto-dump DEX and .so files loaded at runtime. Essential for analyzing packed/protected apps that decrypt code on the fly.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/dex-loader-monitor.js
```

Hooks DexClassLoader, InMemoryDexClassLoader, PathClassLoader, and System.loadLibrary to capture dynamically loaded code.

### reflection-tracer.js

**Purpose:** Defeat reflection-based obfuscation by hooking reflective calls.

**Hooks:** Class.forName, Method.invoke, Field.get/set, Constructor.newInstance. Resolves obfuscated class and method references to their actual targets.

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/reflection-tracer.js
```

### webview-interceptor.js

**Purpose:** Monitor hybrid app WebView activity: JavaScript bridge calls, URL loading, and security settings.

**Hooks:** WebView.loadUrl, evaluateJavascript, addJavascriptInterface, WebViewClient.shouldOverrideUrlLoading, and audits WebView settings (JavaScript enabled, file access, universal access).

```bash
frida -U -f com.example.app -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/webview-interceptor.js
```

---

## Common Script Combinations

### Traffic Interception (Standard)

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

### Traffic Interception (Hardened App)

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/anti-frida-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/root-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

### Full API Discovery

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/api-tracer.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

### Crypto Analysis

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/crypto-tracer.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/stacktrace-helper.js
```

### Packed App Analysis

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/anti-frida-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/dex-loader-monitor.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/reflection-tracer.js
```

### WebView/Hybrid App Analysis

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/webview-interceptor.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/intent-monitor.js
```

### Deep Security Audit

```bash
frida -U -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/anti-frida-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/root-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/crypto-tracer.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/shared-prefs-monitor.js
```

---

## Advanced Frida Techniques

### Anti-Frida Detection Bypass (Layered Approach)

When the app detects Frida (port 27042 check, /proc/self/maps scan, D-Bus protocol detection), use this layered strategy:

**Step 1: Use phantom-frida (preferred)**

```bash
# Read build-info.json for current server name and port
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
```

Phantom-frida covers 16 detection vectors: process name, maps, threads, memfd, symbols, SELinux, libc hooks, D-Bus, port, interfaces, internal symbols, GType, temp paths, binary strings, build config, asset directory. Updated weekly.

**Step 2: Fallback — ajeossida (Frida 16.5.7)**

If phantom-frida still gets detected (rare):

```bash
pip install frida==16.5.7 frida-tools==12.5.1
adb shell /data/local/tmp/ajeossida-server -D &
frida -U -f com.example.app -l script.js
```

Requires downgrading the frida pip package. Only use as last resort.

**Step 3: Runtime anti-detection hooks (extra layer)**

Use `anti-frida-bypass.js` alongside phantom-frida for maximum coverage:

```bash
frida -H 127.0.0.1:<PORT> -f com.example.app \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/anti-frida-bypass.js \
  -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js
```

It hooks: fgets-level maps filtering, port scanning, string comparisons, thread name checks, ptrace, and certificate transparency bypass.

**Step 4: Frida Gadget (if server-based approach fails entirely)**

Automated (recommended):

```bash
bash tools/apk.sh/apk.sh patch app.apk --arch arm64
# Automatically: decompiles, injects gadget .so + smali load, rebuilds, signs
```

Manual (if apk.sh doesn't work):

1. Decompile APK with apktool
2. Add `libfrida-gadget.so` to `lib/arm64-v8a/`
3. Inject `System.loadLibrary("frida-gadget")` in smali of launcher activity
4. Repackage and sign with uber-apk-signer

### Anti-Debugging Bypass

When the app checks `TracerPid` or calls `ptrace(PTRACE_TRACEME)`:

```js
// Handle ptrace self-attach
Interceptor.attach(Module.findExportByName(null, "ptrace"), {
    onEnter: function(args) { this.req = args[0].toInt32(); },
    onLeave: function(retval) {
        if (this.req === 0) retval.replace(ptr(0)); // PTRACE_TRACEME -> success
    }
});

// Java-level debug detection
Java.use("android.os.Debug").isDebuggerConnected.implementation = function() {
    return false;
};
```

### Heap Search for Live Credentials

Search the Java heap for live object instances and extract field values:

```js
// Find all live instances of a class
Java.choose("com.target.app.models.User", {
    onMatch: function(instance) {
        console.log("Token: " + instance.authToken.value);
        console.log("Email: " + instance.email.value);
    },
    onComplete: function() {}
});

// Search for any object containing a specific string
Java.choose("java.lang.String", {
    onMatch: function(instance) {
        if (instance.toString().indexOf("Bearer") !== -1) {
            console.log("Found token: " + instance.toString());
        }
    },
    onComplete: function() {}
});
```

### Cross-Thread Stack Trace Analysis

Java stack traces are lost when execution crosses thread boundaries (ExecutorService, Handler.post, coroutines). Use `stacktrace-helper.js` for automatic linking, or manually:

```js
// Capture parent stack when Runnable is created (not when it runs!)
Java.use("java.util.concurrent.ThreadPoolExecutor").execute.implementation = function(cmd) {
    console.log("ThreadPool task: " + cmd.$className);
    console.log(Java.use("java.lang.Exception").$new().getStackTrace().slice(0, 10).join("\n  "));
    this.execute(cmd);
};
```

### JNI RegisterNatives Capture

When apps use dynamic JNI registration, function names don't appear in the symbol table. Capture the registrations at runtime:

```js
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

### OkHttp Interceptor Chain Analysis

Inspect requests at each stage of the OkHttp interceptor chain. This reveals where auth tokens, HMAC signatures, and encryption are applied:

```js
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

Comparing headers at different chain indices reveals where auth tokens, HMAC signatures, and encryption are applied.

### Certificate Pinning Deep Bypass

Beyond the standard ssl-bypass.js, for specific frameworks:

**Flutter/Cronet (BoringSSL):**

```js
var mod = Process.findModuleByName("libflutter.so") ||
          Process.findModuleByName("libcronet.so");
if (mod) {
    mod.enumerateExports().forEach(function(exp) {
        if (exp.name.indexOf("ssl_crypto_x509") !== -1 ||
            exp.name.indexOf("session_verify_cert_chain") !== -1) {
            Interceptor.attach(exp.address, {
                onLeave: function(r) { r.replace(0x1); }
            });
        }
    });
}

// Also try SSL_set_custom_verify
var fn = Module.findExportByName(null, "SSL_set_custom_verify");
if (fn) Interceptor.attach(fn, {
    onEnter: function(args) {
        args[2] = new NativeCallback(function() { return 0; }, 'int', ['pointer', 'pointer']);
    }
});
```

**Custom native TLS:** Hook `SSL_CTX_set_verify` in `libssl.so`

**React Native:** Hook `TLSSocketModule` or patch network_security_config

### gRPC Interception

```js
var ClientCalls = Java.use("io.grpc.stub.ClientCalls");
ClientCalls.blockingUnaryCall.implementation = function(ch, method, opts, req) {
    console.log("[gRPC] " + method.getFullMethodName());
    console.log("[gRPC] Req: " + req.toString());
    var resp = this.blockingUnaryCall(ch, method, opts, req);
    console.log("[gRPC] Resp: " + resp.toString());
    return resp;
};
```

### Firebase Realtime Database Monitoring

```js
var Ref = Java.use("com.google.firebase.database.DatabaseReference");
Ref.setValue.overload('java.lang.Object').implementation = function(val) {
    console.log("[Firebase] " + this.getPath() + " = " + val);
    return this.setValue(val);
};
```

---

## Frida Codeshare Quick Commands

Pre-built community scripts for common bypass scenarios:

```bash
# Universal SSL pinning bypass (multiple libraries)
frida -U --codeshare ivan-sincek/android-ssl-pinning-bypass -f <pkg>

# Universal root + SSL bypass combined
frida -U --codeshare Q0120S/universal-root-detection-and-ssl-pinning-bypass -f <pkg>

# Anti-root (RootBeer, etc.)
frida -U --codeshare dzonerzy/fridantiroot -f <pkg>
```

---

## Protocol Reverse Engineering

### Protobuf Without Schema

```bash
# Decode raw protobuf
protoc --decode_raw < captured.bin

# Using blackboxprotobuf (pip install blackboxprotobuf)
python3 -c "
import blackboxprotobuf, sys
msg, td = blackboxprotobuf.decode_message(open(sys.argv[1], 'rb').read())
print(msg)
" data.bin
```

### Force QUIC Downgrade

Force QUIC (HTTP/3 over UDP) to downgrade to HTTP/2 over TCP, making traffic interceptable:

```bash
adb shell su -c "iptables -A OUTPUT -p udp --dport 443 -j DROP"
```

### Transparent Proxy (Rooted Device)

Redirect all app traffic without per-app proxy configuration:

```bash
# Redirect HTTPS and HTTP
adb shell su -c "iptables -t nat -A OUTPUT -p tcp --dport 443 -j REDIRECT --to-port 8443"
adb shell su -c "iptables -t nat -A OUTPUT -p tcp --dport 80 -j REDIRECT --to-port 8080"

# Clean up: replace -A with -D
adb shell su -c "iptables -t nat -D OUTPUT -p tcp --dport 443 -j REDIRECT --to-port 8443"
adb shell su -c "iptables -t nat -D OUTPUT -p tcp --dport 80 -j REDIRECT --to-port 8080"
```

### Sensitive Log Harvesting

```bash
adb logcat --pid=$(adb shell pidof <pkg>) | \
  grep -iE "token|bearer|password|session|eyJ[A-Za-z0-9]|api[_-]key|secret|auth"
```

---

## Tips and Best Practices

1. **Always load anti-frida-bypass.js first** when working with protected apps. Load order matters.

2. **Use spawn mode (-f) over attach mode** for hooking. Spawn mode hooks the app from the very beginning, catching early initialization code.

3. **Combine phantom-frida + anti-frida-bypass.js** for maximum stealth against heavily protected apps.

4. **Use stacktrace-helper.js alongside crypto-tracer.js** to trace who initiated cryptographic operations across thread boundaries.

5. **For packed apps**, use dex-loader-monitor.js to automatically dump decrypted DEX as it's loaded, rather than trying to decrypt it statically.

6. **When http-logger.js shows encrypted request bodies**, add crypto-tracer.js to capture the encryption keys and algorithms being used.

7. **For Flutter apps**, standard Java-level hooks won't work for Dart code. Focus on network interception (ssl-bypass.js + BoringSSL bypass) and native function hooking.
