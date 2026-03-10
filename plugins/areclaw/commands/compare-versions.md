---
allowed-tools: Bash, Read, Glob, Grep, Write, Edit
description: Compare two versions of an Android app — diff permissions, APIs, security, and code changes
user-invocable: true
argument-hint: <old.apk> <new.apk>
argument: paths to two APK files to compare (old version first, new version second)
---

# /compare-versions

Compare two versions of the same Android application to identify what changed between releases: new features, security modifications, API additions or removals, permission changes, and protection updates.

## Instructions

### 1. Parse the arguments and decompile both versions

The first argument is the OLD version, the second is the NEW version.

```bash
# Detect protections on both
apkid $OLD_APK
apkid $NEW_APK

# Decompile both with jadx
jadx -d workspace/output/old_version --deobf $OLD_APK
jadx -d workspace/output/new_version --deobf $NEW_APK

# Decode resources and smali for both
apktool d -o workspace/output/old_version-smali $OLD_APK
apktool d -o workspace/output/new_version-smali $NEW_APK
```

### 2. Diff the AndroidManifest

#### 2a. Compare permissions
```bash
grep 'uses-permission' workspace/output/old_version-smali/AndroidManifest.xml | sort > /tmp/perms_old.txt
grep 'uses-permission' workspace/output/new_version-smali/AndroidManifest.xml | sort > /tmp/perms_new.txt
diff /tmp/perms_old.txt /tmp/perms_new.txt
```

Flag new dangerous permissions and removed permissions.

#### 2b. Compare components
```bash
grep -E 'activity |service |receiver |provider ' workspace/output/old_version-smali/AndroidManifest.xml | sort > /tmp/comp_old.txt
grep -E 'activity |service |receiver |provider ' workspace/output/new_version-smali/AndroidManifest.xml | sort > /tmp/comp_new.txt
diff /tmp/comp_old.txt /tmp/comp_new.txt
```

Flag new exported components, removed components, and changed intent-filters.

#### 2c. Compare SDK versions and security flags

Check for changes in: `targetSdkVersion`, `minSdkVersion`, `debuggable`, `allowBackup`, `networkSecurityConfig`.

### 3. Diff the code

#### 3a. Compare file trees
```bash
find workspace/output/old_version -name "*.java" | sed 's|workspace/output/old_version/||' | sort > /tmp/files_old.txt
find workspace/output/new_version -name "*.java" | sed 's|workspace/output/new_version/||' | sort > /tmp/files_new.txt

# New files
comm -13 /tmp/files_old.txt /tmp/files_new.txt > /tmp/new_files.txt
# Removed files
comm -23 /tmp/files_old.txt /tmp/files_new.txt > /tmp/removed_files.txt
# Common files (candidates for content diff)
comm -12 /tmp/files_old.txt /tmp/files_new.txt > /tmp/common_files.txt
```

#### 3b. Diff key files for security-relevant changes

Focus on files likely to contain security-relevant changes:
- Network configuration classes
- Auth and login related classes
- API interface definitions
- Crypto utility classes
- SharedPreferences usage

```bash
diff -rq workspace/output/old_version workspace/output/new_version | head -50
```

### 4. Diff the API surface

#### 4a. Compare endpoints
```bash
grep -rn '@GET\|@POST\|@PUT\|@DELETE\|@PATCH' workspace/output/old_version/ | sort > /tmp/api_old.txt
grep -rn '@GET\|@POST\|@PUT\|@DELETE\|@PATCH' workspace/output/new_version/ | sort > /tmp/api_new.txt
```

Identify new endpoints, removed endpoints, changed paths, and changed parameters.

#### 4b. Compare base URLs
```bash
grep -rn 'baseUrl\|BASE_URL\|API_URL' workspace/output/old_version/ > /tmp/urls_old.txt
grep -rn 'baseUrl\|BASE_URL\|API_URL' workspace/output/new_version/ > /tmp/urls_new.txt
```

### 5. Diff security posture

Check for changes across these areas:
- **Pinning**: Added or removed certificate pinning? Changed pinned certificates? Modified `network_security_config.xml`?
- **Cryptography**: New algorithms introduced? Changed key lengths? New encryption or signing logic?
- **Protections**: Added root detection? Added Frida detection? Added integrity checks? Changed obfuscation level?
- **Data storage**: New SharedPreferences keys? New database tables? Changed storage patterns?

### 6. Diff native libraries

```bash
unzip -l $OLD_APK | grep '\.so' | sort > /tmp/so_old.txt
unzip -l $NEW_APK | grep '\.so' | sort > /tmp/so_new.txt
diff /tmp/so_old.txt /tmp/so_new.txt
```

New native libraries may indicate new features or new security measures.

### 7. Generate the comparison report

Save the report to `workspace/reports/compare-<pkg>-<old_ver>-vs-<new_ver>.md` with this structure:

```markdown
# Version Comparison: <App Name>
**Old Version**: X.Y.Z (versionCode)
**New Version**: X.Y.Z (versionCode)
**Date**: YYYY-MM-DD

## Summary
<Key changes in 3-5 bullet points>

## Permissions
### Added
- <permission> — <risk assessment>
### Removed
- <permission>

## Components
### New
- <component type> <name> — exported: yes/no
### Removed
- ...

## API Changes
### New Endpoints
| Method | Path | Notes |
### Removed Endpoints
| Method | Path | Notes |
### Modified Endpoints
| Method | Path | What Changed |

## Security Changes
### Improvements
- <change> — <impact>
### Regressions
- <change> — <risk>

## Notable Code Changes
<Summary of significant code modifications>

## New Dependencies
<New third-party libraries added>
```

Refer to `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/` for Python helpers and `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for Frida scripts.
