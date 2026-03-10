---
allowed-tools: Bash, Read, Glob, Grep, Write, Edit
description: Discover, document, and map all API endpoints of an Android application
user-invocable: true
argument-hint: <package-name>
argument: package name (com.example.app) or path to an APK file
---

# /find-api

Discover and document the complete API surface of an Android application. The goal is to produce output detailed enough that a developer could rebuild the API client from it, including a Markdown API reference and an optional Postman collection.

## Instructions

### 1. Decompile the application (if not already done)

If a decompiled output directory does not already exist for this package, decompile the APK:

```bash
jadx -d workspace/output/$PKG --deobf $APK
```

If the user provided a package name without a local APK, acquire it first:

```bash
justapk download <package-name> -o workspace/samples/
```

### 2. Run automated endpoint scanning

```bash
# apkleaks finds URLs, endpoints, and API keys quickly
apkleaks -f $APK --json -o workspace/reports/$PKG-endpoints.json
```

Review the output. apkleaks often catches endpoints that manual grep misses, including string concatenation patterns and BuildConfig fields.

### 3. Search for Retrofit interfaces

This is typically the richest source of API information:

```bash
grep -rn '@GET\|@POST\|@PUT\|@DELETE\|@PATCH\|@HEAD\|@HTTP' workspace/output/$PKG/
```

For each interface found:
- Map method to HTTP verb and path.
- Map `@Query`, `@Field`, `@Body`, and `@Path` parameters.
- Map the return type (usually `Call<Model>` or `Observable<Model>`).
- Locate the model classes for request and response types.

### 4. Discover base URLs

```bash
grep -rn 'baseUrl\|BASE_URL\|API_URL\|SERVER_URL\|ENDPOINT\|api_host' workspace/output/$PKG/
grep -rn 'https\?://[a-zA-Z0-9.-]*api[a-zA-Z0-9.-]*' workspace/output/$PKG/
```

### 5. Search for non-Retrofit HTTP usage

```bash
# Direct HTTP clients
grep -rn 'HttpURLConnection\|OkHttpClient\|Volley\|WebView.*loadUrl' workspace/output/$PKG/

# WebSocket and real-time connections
grep -rn 'WebSocket\|ws://\|wss://\|Socket\.IO\|firebase' workspace/output/$PKG/

# GraphQL and gRPC
grep -rn 'graphql\|/graphql\|query.*{.*}\|ManagedChannel\|\.grpc\.' workspace/output/$PKG/
```

### 6. Handle obfuscation (if endpoints are not visible)

If endpoint strings appear obfuscated:
- Look for string constants with URL patterns (`/api/`, `/v1/`, `/v2/`).
- Look for JSON field names — they reveal data models even when class names are obfuscated.
- Check `strings.xml` and other resource files for URLs.
- Check `res/raw/` and `assets/` for config files.

### 7. Perform dynamic discovery (if a device is available and static analysis is insufficient)

Check for a connected device with `adb devices`. If static analysis yielded incomplete results:

```bash
# Option A: Frida API tracer (captures Retrofit calls)
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/api-tracer.js

# Option B: Full HTTP logging (captures all traffic)
frida -U -f $PKG -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/ssl-bypass.js -l ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/http-logger.js
```

Navigate the app to trigger API calls:

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py snapshot
# Walk through key screens to exercise endpoints
```

Save captured traffic to `workspace/traffic/$PKG-traffic.json`.

Refer to `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for all available Frida scripts.

### 8. Correlate findings into a complete API map

Build the complete picture:
- **UI Screen to Activity to API Call**: Which screen triggers which endpoint.
- **Auth Flow**: Login endpoint, token acquisition, how the token is passed, refresh flow.
- **Data Models**: Request and response JSON structures.

### 9. Generate API documentation

Save Markdown documentation to `workspace/reports/$PKG-api.md` with this structure:

```markdown
# API Documentation: <App Name>

## Base URLs
- Production: https://api.example.com
- CDN: https://cdn.example.com

## Authentication
- Type: Bearer JWT / API Key / OAuth2
- Login: POST /auth/login -> { access_token, refresh_token }
- Token passed via: Authorization header / cookie / custom header

## Endpoints

### Auth
| Method | Path | Auth | Body | Response |
|--------|------|------|------|----------|
| POST | /auth/login | No | { email, password } | { token, user } |

### Users
| Method | Path | Auth | Params | Response |
...
```

### 10. Generate a Postman collection (if traffic was captured)

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/traffic_to_collection.py frida workspace/traffic/$PKG-traffic.json \
  --name "$PKG API" \
  --output workspace/collections/$PKG.json
```

Report to the user: number of unique endpoints discovered, base URLs found, authentication mechanism detected, and paths to the generated documentation and collection files.

Refer to `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/` for Python helpers and `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for Frida scripts.
