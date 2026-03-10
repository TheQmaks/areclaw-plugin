# Search Patterns: Expert Grep/Regex for Android Security Analysis

Comprehensive collection of search patterns for finding security-relevant code in decompiled Android applications. These patterns work directly with grep, ripgrep, or any regex-based search tool.

**Always search both jadx output (Java) AND apktool output (smali)** for maximum coverage.

---

## API and Network Patterns

### Retrofit Endpoints

```bash
# HTTP method annotations (primary endpoint discovery)
grep -rn '@GET\|@POST\|@PUT\|@DELETE\|@PATCH\|@HEAD\|@HTTP' workspace/output/<pkg>/

# Parameter annotations
grep -rn '@Query\|@QueryMap\|@Path\|@Body\|@Field\|@FieldMap\|@Part\|@Header\|@HeaderMap' workspace/output/<pkg>/

# Static headers
grep -rn '@Headers' workspace/output/<pkg>/
```

### Base URLs

```bash
# Base URL configuration (find API roots)
grep -rnE 'Retrofit\.Builder|\.baseUrl\(|BASE_URL|API_URL|SERVER_URL|ENDPOINT|api_host' workspace/output/<pkg>/

# All HTTP/HTTPS URLs
grep -rnE '"https?://[^"]*"' workspace/output/<pkg>/

# Base URL constants (common naming patterns)
grep -rnE 'BASE_URL|API_BASE|SERVER_URL|API_URL|ENDPOINT|api_host|host_url|server_host' workspace/output/<pkg>/
```

### OkHttp

```bash
# Request building
grep -rnE 'Request\.Builder|Request\.Builder|\.url\(|\.post\(|\.put\(|\.delete\(|\.patch\(' workspace/output/<pkg>/

# URL construction
grep -rnE 'HttpUrl|\.addQueryParameter|\.addPathSegment' workspace/output/<pkg>/

# Interceptors (often add auth headers, signing)
grep -rnE 'Interceptor|addInterceptor|addNetworkInterceptor|intercept\(' workspace/output/<pkg>/

# Response handling
grep -rnE '\.execute\(\)|\.enqueue\(' workspace/output/<pkg>/
```

### Direct HTTP

```bash
# HttpURLConnection
grep -rnE 'HttpURLConnection|HttpsURLConnection|openConnection|setRequestMethod|setRequestProperty' workspace/output/<pkg>/

# Volley
grep -rnE 'StringRequest|JsonObjectRequest|JsonArrayRequest|Volley\.newRequestQueue|RequestQueue' workspace/output/<pkg>/

# WebView URL loading
grep -rnE 'WebView\.loadUrl|loadUrl\(|evaluateJavascript' workspace/output/<pkg>/
```

### GraphQL

```bash
# GraphQL endpoints and queries (check for introspection — often left enabled!)
grep -rnE '/graphql|query\s*\{|mutation\s*\{|graphql|__schema|__typename|introspection' workspace/output/<pkg>/
```

### gRPC and Protobuf

```bash
# gRPC usage
grep -rnE 'ManagedChannel|ManagedChannelBuilder|\.grpc\.|protobuf|\.proto' workspace/output/<pkg>/

# Protobuf generated classes
grep -rnE 'com\.google\.protobuf|GeneratedMessageLite' workspace/output/<pkg>/
```

### WebSocket

```bash
# WebSocket connections
grep -rnE 'WebSocket|ws://|wss://|OkHttpClient.*newWebSocket' workspace/output/<pkg>/
```

---

## Authentication and Secrets

### Auth Headers and Tokens

```bash
# Auth-related strings
grep -rnE 'Bearer|Authorization|X-API-Key|access_token|refresh_token|id_token|OAuth' workspace/output/<pkg>/

# JWT tokens (base64-encoded JSON)
grep -rnE 'JWT|eyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+' workspace/output/<pkg>/
```

### API Keys (Service-Specific Patterns)

These are high-confidence patterns that match known API key formats:

```bash
# Google API Key
grep -rnE 'AIza[0-9A-Za-z\-_]{35}' workspace/output/<pkg>/

# AWS Access Key
grep -rnE 'AKIA[0-9A-Z]{16}' workspace/output/<pkg>/

# OpenAI API Key
grep -rnE 'sk-[a-z0-9]{48}' workspace/output/<pkg>/

# Stripe Secret Key
grep -rnE 'sk_live_[a-zA-Z0-9]{24,}' workspace/output/<pkg>/

# Stripe Restricted Key (rk_live_)
grep -rnE 'rk_live_[0-9a-zA-Z]{24,}' workspace/output/<pkg>/

# GitHub Personal Access Token
grep -rnE 'ghp_[a-zA-Z0-9]{36}' workspace/output/<pkg>/

# Slack Token
grep -rnE 'xox[bpsar]-[a-zA-Z0-9-]+' workspace/output/<pkg>/

# Slack Token (specific format)
grep -rnE 'xox[bpsar]-[0-9]{10,12}-[0-9]{10,12}-[a-zA-Z0-9]{24}' workspace/output/<pkg>/

# SendGrid API Key
grep -rnE 'SG\.[a-zA-Z0-9_-]{22}\.[a-zA-Z0-9_-]{43}' workspace/output/<pkg>/

# Firebase Server Key (FCM)
grep -rnE 'AAAA[A-Za-z0-9_-]{7}:[A-Za-z0-9_-]{140}' workspace/output/<pkg>/

# Google OAuth Client ID
grep -rnE '[0-9]+-[a-z0-9]{32}\.apps\.googleusercontent\.com' workspace/output/<pkg>/
```

### Firebase Configuration

```bash
# Firebase references
grep -rnE 'firebase|firebaseio\.com|\.firebaseapp\.com|google-services\.json' workspace/output/<pkg>/

# Firebase API key
grep -rnE 'AIzaSy[0-9A-Za-z\-_]{33}' workspace/output/<pkg>/
```

### Private Keys and Connection Strings

```bash
# Private key headers
grep -rnE '-----BEGIN (RSA |EC |DSA |)PRIVATE KEY-----' workspace/output/<pkg>/

# Database/service connection strings
grep -rnE 'mongodb://|postgres://|mysql://|redis://|amqp://|jdbc:' workspace/output/<pkg>/
```

### Hardcoded Credentials

```bash
# Generic credential patterns (cast a wide net)
grep -rnE 'password|passwd|secret|api_key|apikey|private_key|client_secret|token' workspace/output/<pkg>/

# More targeted: assignment patterns
grep -rnE '(password|secret|api_key|token)\s*=\s*"[^"]{4,}"' workspace/output/<pkg>/
```

---

## Cryptography (Weak Patterns)

### Weak Algorithms

```bash
# ECB mode, DES, RC4, weak hashing
grep -rnE 'ECB|DES|DESede|RC4|MD5|SHA1(?![\d])|SHA-1' workspace/output/<pkg>/

# Insecure random number generators
grep -rnE 'java\.util\.Random(?!\.)|Math\.random' workspace/output/<pkg>/
```

### Precise Crypto Misuse (High Confidence)

These patterns indicate specific, exploitable cryptographic weaknesses:

```bash
# AES with no mode specified = defaults to ECB (insecure!)
grep -rnE 'Cipher\.getInstance\("AES"\)' workspace/output/<pkg>/

# Hardcoded IV (initialization vector)
grep -rnE 'IvParameterSpec\(.*new byte' workspace/output/<pkg>/

# java.util.Random used for crypto (predictable)
grep -rnE 'new Random\(\)' workspace/output/<pkg>/

# Empty trust manager (accepts ALL certificates — MITM vulnerability)
grep -rnE 'checkServerTrusted.*\{\s*\}' workspace/output/<pkg>/

# WebView SSL error bypass (MITM vulnerability)
grep -rnE 'onReceivedSslError.*proceed' workspace/output/<pkg>/
```

### Key Material

```bash
# Key/IV construction
grep -rnE 'SecretKeySpec|IvParameterSpec|PBEKeySpec|KeyGenerator' workspace/output/<pkg>/

# Cipher algorithm strings
grep -rnE 'AES/CBC/PKCS5|AES/ECB|DES/|Blowfish' workspace/output/<pkg>/
```

### Certificate and TLS

```bash
# TLS/certificate handling
grep -rnE 'X509TrustManager|checkServerTrusted|HostnameVerifier' workspace/output/<pkg>/
grep -rnE 'TrustManager|SSLSocketFactory|CertificatePinner' workspace/output/<pkg>/
```

---

## Data Storage

### SharedPreferences

```bash
grep -rnE 'getSharedPreferences|SharedPreferences|\.edit\(\)|putString|getString' workspace/output/<pkg>/
```

### SQLite and Room

```bash
grep -rnE 'SQLiteDatabase|SQLiteOpenHelper|Room|@Database|@Entity|@Dao|@Query' workspace/output/<pkg>/
```

### File I/O

```bash
grep -rnE 'openFileOutput|openFileInput|getExternalStorage|getFilesDir|getCacheDir' workspace/output/<pkg>/
grep -rnE 'Environment\.getExternalStorageDirectory' workspace/output/<pkg>/
```

### Android Keystore

```bash
grep -rnE 'KeyStore\.getInstance|AndroidKeyStore|setKeyEntry' workspace/output/<pkg>/
```

---

## Security-Sensitive Code

### WebView Risks

```bash
# JavaScript enabled (required for XSS)
grep -rnE 'setJavaScriptEnabled' workspace/output/<pkg>/

# JavaScript bridge (high risk if URL is controllable)
grep -rnE 'addJavascriptInterface' workspace/output/<pkg>/

# File access from WebView
grep -rnE 'setAllowFileAccess|setAllowUniversalAccessFromFileURLs|setAllowFileAccessFromFileURLs' workspace/output/<pkg>/

# Dynamic URL loading (check if user-controlled)
grep -rnE 'evaluateJavascript|loadUrl\(.*get\|intent\|extra\|param\|query\|uri' workspace/output/<pkg>/
```

### Deep Links

```bash
# Manifest deep link declarations
grep -rnE 'android:scheme=|android:host=|android:pathPrefix=|android:pathPattern=' workspace/output/<pkg>/

# Intent filter VIEW action
grep -rnE 'intent-filter.*VIEW|AppLinks' workspace/output/<pkg>/
```

### IPC (Inter-Process Communication)

```bash
# Exported components (attack surface)
grep -rnE 'exported="true"' workspace/output/<pkg>/

# Permission declarations
grep -rnE 'android:permission=' workspace/output/<pkg>/

# Component types
grep -rnE 'ContentProvider|BroadcastReceiver' workspace/output/<pkg>/

# Service and broadcast operations
grep -rnE 'bindService|startService|sendBroadcast' workspace/output/<pkg>/
```

### Dangerous Permissions

```bash
grep -rnE 'READ_CONTACTS|READ_SMS|READ_CALL_LOG|ACCESS_FINE_LOCATION|CAMERA' workspace/output/<pkg>/
grep -rnE 'RECORD_AUDIO|READ_EXTERNAL_STORAGE|WRITE_EXTERNAL_STORAGE' workspace/output/<pkg>/
```

### Logging (Potential Data Leaks)

```bash
grep -rnE 'Log\.d|Log\.e|Log\.i|Log\.v|Log\.w|System\.out\.print|\.log\(' workspace/output/<pkg>/
```

---

## Anti-Analysis Detection

### Root Detection

```bash
grep -rnE 'su|/system/xbin/su|isRooted|RootBeer|rootCheck|SafetyNet' workspace/output/<pkg>/
grep -rnE 'com\.scottyab\.rootbeer|com\.topjohnwu\.magisk' workspace/output/<pkg>/
```

### Emulator Detection

```bash
grep -rnE 'Build\.FINGERPRINT|Build\.MODEL|goldfish|sdk_gphone|generic' workspace/output/<pkg>/
grep -rnE 'ro\.hardware|ro\.kernel\.qemu' workspace/output/<pkg>/
```

### Frida Detection

```bash
grep -rnE 'frida|xposed|substrate|/proc/self/maps|/proc/self/status' workspace/output/<pkg>/
grep -rnE 'tcp.*27042|LIBFRIDA' workspace/output/<pkg>/
```

### Debugger Detection

```bash
grep -rnE 'isDebuggerConnected|Debug\.isDebuggerConnected|TracerPid' workspace/output/<pkg>/
grep -rnE 'ptrace|android:debuggable' workspace/output/<pkg>/
```

### Integrity Checks

```bash
grep -rnE 'checkSignature|PackageInfo\.signatures|apkDigest' workspace/output/<pkg>/
```

### Dynamic Loading and Hidden Functionality

```bash
# Dynamic class loading (may indicate packing or hidden features)
grep -rnE 'DexClassLoader|InMemoryDexClassLoader|PathClassLoader' workspace/output/<pkg>/

# Reflective class loading with dynamic names
grep -rnE 'Class\.forName\(.*var|Class\.forName\(.*get' workspace/output/<pkg>/

# Runtime command execution
grep -rnE 'Runtime\.getRuntime\(\)\.exec' workspace/output/<pkg>/
grep -rnE 'ProcessBuilder' workspace/output/<pkg>/
```

---

## Technology Stack Detection

### Flutter

```bash
# Check for Flutter .so
unzip -l <apk> | grep 'libflutter.so\|libapp.so'
```

### React Native

```bash
# Check for JS bundle
unzip -l <apk> | grep 'index.android.bundle'

# Check for Hermes bytecode
unzip -l <apk> | grep 'hermes'
```

### Unity IL2CPP

```bash
# Check for Unity libraries
unzip -l <apk> | grep 'libil2cpp.so\|global-metadata.dat'
```

### Xamarin

```bash
# Check for Xamarin libraries
unzip -l <apk> | grep 'libxamarin'

# Check for .NET assemblies
unzip -l <apk> | grep 'assemblies/'
```

### Packer Detection

```bash
# Chinese packers
unzip -l <apk> | grep -E 'libjiagu\.so|libDexHelper\.so|libsecexe\.so|libprotectClass\.so'

# DexProtector signatures
grep -rnE 'dexprotector|DexProtector' workspace/output/<pkg>/
```

---

## Obfuscator Identification

| Search Pattern | Obfuscator | Deobfuscation Tool |
|---|---|---|
| `ZKM` in strings, control flow mangling | Zelix KlassMaster | java-deobfuscator (`zelix.StringEncryptionTransformer`) |
| Stringer encrypted strings | Stringer | java-deobfuscator (`stringer.StringDecryptionTransformer`) |
| Allatori string encryption | Allatori | java-deobfuscator (`allatori.StringEncryptionTransformer`) |
| DashO control flow | DashO | java-deobfuscator (DashO transformers) |
| Heavy flow obfuscation + string encryption | Mixed | threadtear (string decryption, flow, reflection removal) |
| Number obfuscation + string encryption | Custom | narumii Deobfuscator |
| Many `a/b/c` single-letter classes | ProGuard/R8 | Look for mapping.txt; use member patterns to infer names |

---

## Search Strategy

Follow this order for systematic analysis:

1. **Technology detection** — Determine the framework (Flutter, React Native, Unity, native) before searching Java code
2. **APKiD scan** — Run `apkid <apk>` to identify protections
3. **Base URLs** — Find where the API root is configured
4. **Retrofit interfaces** — They give the clearest picture of all API endpoints
5. **Interceptors** — Reveal auth schemes and common headers
6. **Hardcoded URLs** — Catch one-off API calls outside the main client
7. **Secret scanning** — Run apkleaks + trufflehog for automated secret discovery
8. **Crypto patterns** — Check for weak algorithms and hardcoded keys
9. **WebView/deep link** — Check for injection points
10. **Anti-analysis** — Understand what protections are in place before dynamic analysis

### Tips

- Always search **both** jadx output (Java source) and apktool output (smali) — some patterns are only visible in one format
- Use `--json` output from apkleaks for machine-parseable results
- Run trufflehog on the decompiled source (not the APK) for best coverage
- For obfuscated apps, strings are often the only remaining human-readable content — search strings aggressively
- Check `res/values/strings.xml` and `assets/` directory for configuration files containing secrets
- Look in BuildConfig class for debug flags and API URLs
