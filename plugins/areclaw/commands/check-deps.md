---
allowed-tools: Bash, Read
description: Verify that all required and optional tools are installed for Android security analysis
user-invocable: true
argument-hint: ""
argument: no arguments needed
---

# /check-deps

Verify that all required and optional dependencies for areclaw are installed and accessible. Reports missing tools with installation hints.

## Instructions

### 1. Run the dependency checker

```bash
bash ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/check-deps.sh
```

### 2. Interpret the results

The script outputs machine-readable status lines:
- `DEP_OK:<tool>` — installed and ready
- `INSTALL_REQUIRED:<tool>` — must install before analysis
- `INSTALL_OPTIONAL:<tool>` — recommended but not blocking

### 3. Report to the user

Summarize which tools are installed, which are missing, and provide installation instructions for any missing required dependencies. If optional tools are missing, mention what capabilities they add.

For missing tools, suggest running the automated installer:

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/install-deps.py
```
