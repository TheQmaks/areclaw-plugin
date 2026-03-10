#!/usr/bin/env bash
# check-deps.sh — Verify areclaw dependencies and report status
# Output includes machine-readable lines for each dependency:
#   DEP_OK:<dep>             — installed and ready
#   INSTALL_REQUIRED:<dep>   — must install before use
#   INSTALL_OPTIONAL:<dep>   — recommended but not blocking
# Exit code: 0 = all required deps OK, 1 = missing required deps.
set -euo pipefail

REQUIRED_JAVA_MAJOR=17
REQUIRED_PYTHON_MAJOR=3
REQUIRED_PYTHON_MINOR=10

errors=0
missing_required=()
missing_optional=()
ok_deps=()

# ── Platform detection ────────────────────────────────────
detect_platform() {
    local uname_s
    uname_s="$(uname -s 2>/dev/null || echo "Unknown")"

    case "$uname_s" in
        MINGW*|MSYS*|CYGWIN*)
            PLATFORM="windows"
            PLATFORM_LABEL="Windows (Git Bash / MSYS)"
            ;;
        Linux)
            if grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
                PLATFORM="wsl"
                PLATFORM_LABEL="WSL (Windows Subsystem for Linux)"
            else
                PLATFORM="linux"
                PLATFORM_LABEL="Linux"
            fi
            ;;
        Darwin)
            PLATFORM="macos"
            PLATFORM_LABEL="macOS"
            ;;
        *)
            PLATFORM="unknown"
            PLATFORM_LABEL="Unknown ($uname_s)"
            ;;
    esac
}

# ── Helpers ───────────────────────────────────────────────
mark_ok() {
    local dep="$1"
    local detail="$2"
    echo "[+] $dep — $detail"
    ok_deps+=("$dep")
}

mark_missing_required() {
    local dep="$1"
    local hint="${2:-}"
    echo "[x] $dep — NOT FOUND${hint:+ ($hint)}"
    errors=$((errors + 1))
    missing_required+=("$dep")
}

mark_missing_optional() {
    local dep="$1"
    local hint="${2:-}"
    echo "[-] $dep — not found (optional)${hint:+ — $hint}"
    missing_optional+=("$dep")
}

# Try python3 first, then python (Windows often only has python)
find_python() {
    if command -v python3 &>/dev/null; then
        echo "python3"
    elif command -v python &>/dev/null; then
        echo "python"
    else
        echo ""
    fi
}

# ── Main ──────────────────────────────────────────────────
detect_platform

echo "=== areclaw: Dependency Check ==="
echo "Platform: $PLATFORM_LABEL"
echo

echo "--- Required Dependencies ---"
echo

# ── Java 17+ ─────────────────────────────────────────────
if command -v java &>/dev/null; then
    java_version_output=$(java -version 2>&1 | head -1)
    # Parse major version from strings like: openjdk version "17.0.2" or "1.8.0_312"
    java_version=$(echo "$java_version_output" | sed -n 's/.*"\([0-9]*\)\..*/\1/p')
    if [[ -z "$java_version" ]]; then
        java_version=$(echo "$java_version_output" | grep -oE '[0-9]+' | head -1)
    fi
    # Handle legacy 1.x format (e.g., "1.8" means Java 8)
    if [[ "$java_version" == "1" ]]; then
        java_version=$(echo "$java_version_output" | sed -n 's/.*"1\.\([0-9]*\)\..*/\1/p')
    fi

    if [[ -n "$java_version" ]] && (( java_version >= REQUIRED_JAVA_MAJOR )); then
        mark_ok "java" "version $java_version detected"
    else
        mark_missing_required "java" "version $java_version found, need $REQUIRED_JAVA_MAJOR+"
    fi
else
    mark_missing_required "java" "install JDK $REQUIRED_JAVA_MAJOR+"
fi

# ── Python 3.10+ ─────────────────────────────────────────
PYTHON_CMD=$(find_python)
if [[ -n "$PYTHON_CMD" ]]; then
    py_version_output=$($PYTHON_CMD --version 2>&1)
    py_major=$(echo "$py_version_output" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 | cut -d. -f1)
    py_minor=$(echo "$py_version_output" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 | cut -d. -f2)

    if [[ -n "$py_major" ]] && [[ -n "$py_minor" ]]; then
        if (( py_major > REQUIRED_PYTHON_MAJOR )) || \
           { (( py_major == REQUIRED_PYTHON_MAJOR )) && (( py_minor >= REQUIRED_PYTHON_MINOR )); }; then
            mark_ok "python" "$py_version_output ($PYTHON_CMD)"
        else
            mark_missing_required "python" "$py_version_output found, need ${REQUIRED_PYTHON_MAJOR}.${REQUIRED_PYTHON_MINOR}+"
        fi
    else
        mark_missing_required "python" "could not parse version from: $py_version_output"
    fi
else
    mark_missing_required "python" "install Python ${REQUIRED_PYTHON_MAJOR}.${REQUIRED_PYTHON_MINOR}+"
fi

# ── adb ──────────────────────────────────────────────────
if command -v adb &>/dev/null; then
    adb_version=$(adb version 2>/dev/null | head -1 || echo "unknown")
    mark_ok "adb" "$adb_version"
else
    mark_missing_required "adb" "install Android SDK Platform-Tools"
fi

# ── jadx ─────────────────────────────────────────────────
if command -v jadx &>/dev/null; then
    jadx_version=$(jadx --version 2>/dev/null || echo "unknown")
    mark_ok "jadx" "version $jadx_version"
else
    mark_missing_required "jadx" "run install-deps.py or download from github.com/skylot/jadx"
fi

# ── apktool ──────────────────────────────────────────────
apktool_found=false
if command -v apktool &>/dev/null; then
    apktool_version=$(apktool --version 2>/dev/null || echo "unknown")
    mark_ok "apktool" "version $apktool_version"
    apktool_found=true
fi
# Also check jar-based invocation (common on Windows)
if [[ "$apktool_found" == false ]]; then
    # Look for apktool.jar in common locations
    for jar_candidate in \
        "${ANDROID_RE_HOME:-}/tools/apktool/apktool.jar" \
        "tools/apktool/apktool.jar" \
        "$HOME/apktool/apktool.jar"; do
        if [[ -f "$jar_candidate" ]] && command -v java &>/dev/null; then
            apktool_version=$(java -jar "$jar_candidate" --version 2>/dev/null || echo "unknown")
            mark_ok "apktool" "version $apktool_version (jar: $jar_candidate)"
            apktool_found=true
            break
        fi
    done
fi
if [[ "$apktool_found" == false ]]; then
    mark_missing_required "apktool" "install via install-deps.py"
fi

# ── frida ────────────────────────────────────────────────
if command -v frida &>/dev/null; then
    frida_version=$(frida --version 2>/dev/null || echo "unknown")
    mark_ok "frida" "version $frida_version"
else
    mark_missing_required "frida" "pip install frida-tools"
fi

# ── apkid ───────────────────────────────────────────────
if command -v apkid &>/dev/null; then
    apkid_version=$(pip show apkid 2>/dev/null | grep -i '^Version:' | awk '{print $2}' || echo "unknown")
    mark_ok "apkid" "$apkid_version"
else
    mark_missing_required "apkid" "pip install apkid — packer/obfuscator detection"
fi

# ── apkleaks ────────────────────────────────────────────
if command -v apkleaks &>/dev/null; then
    apkleaks_version=$(pip show apkleaks 2>/dev/null | grep -i '^Version:' | awk '{print $2}' || echo "unknown")
    mark_ok "apkleaks" "$apkleaks_version"
else
    mark_missing_required "apkleaks" "pip install apkleaks — APK secret/URL scanner"
fi

echo
echo "--- Optional Dependencies ---"
echo

# ── objection (optional) ─────────────────────────────────
if command -v objection &>/dev/null; then
    objection_version=$(objection --version 2>/dev/null || echo "unknown")
    mark_ok "objection" "$objection_version"
else
    mark_missing_optional "objection" "pip install objection — runtime exploration tool"
fi

# ── trufflehog (optional) ───────────────────────────────
if command -v trufflehog &>/dev/null; then
    trufflehog_version=$(pip show trufflehog 2>/dev/null | grep -i '^Version:' | awk '{print $2}' || echo "unknown")
    mark_ok "trufflehog" "$trufflehog_version"
else
    mark_missing_optional "trufflehog" "800+ secret detectors with live validation"
fi

# ── justapk (optional) ──────────────────────────────────
if command -v justapk &>/dev/null; then
    justapk_version=$(pip show justapk 2>/dev/null | grep -i '^Version:' | awk '{print $2}' || echo "unknown")
    mark_ok "justapk" "$justapk_version"
else
    mark_missing_optional "justapk" "pip install justapk — multi-source APK downloader"
fi

# ── mitmproxy (optional) ────────────────────────────────
if command -v mitmdump &>/dev/null; then
    mitm_version=$(mitmdump --version 2>/dev/null | head -1 || echo "unknown")
    mark_ok "mitmproxy" "$mitm_version"
else
    mark_missing_optional "mitmproxy" "pip install mitmproxy — HTTP/HTTPS traffic interception"
fi

# ── Machine-readable summary ─────────────────────────────
echo
echo "--- Machine-Readable Status ---"

for dep in "${ok_deps[@]}"; do
    echo "DEP_OK:$dep"
done
if [[ ${#missing_required[@]} -gt 0 ]]; then
    for dep in "${missing_required[@]}"; do
        echo "INSTALL_REQUIRED:$dep"
    done
fi
if [[ ${#missing_optional[@]} -gt 0 ]]; then
    for dep in "${missing_optional[@]}"; do
        echo "INSTALL_OPTIONAL:$dep"
    done
fi

# ── Final summary ────────────────────────────────────────
echo
total_ok=${#ok_deps[@]}
total_req=${#missing_required[@]}
total_opt=${#missing_optional[@]}

if (( errors > 0 )); then
    echo "RESULT: $total_req required dependency/ies missing, $total_opt optional missing."
    echo "Install required tools before running areclaw skills."
    _SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    echo "Run the installer: python ${_SCRIPT_DIR}/install-deps.py"
    exit 1
else
    if (( total_opt > 0 )); then
        echo "RESULT: All required dependencies OK. $total_opt optional tool(s) missing."
        echo "Optional tools enhance analysis but are not required."
    else
        echo "RESULT: All dependencies installed ($total_ok tools). Ready for analysis."
    fi
    exit 0
fi
