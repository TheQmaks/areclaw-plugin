---
allowed-tools: Bash, Read, Glob, Grep, Write, Edit
description: Automated account registration in an Android app using temp email and UI automation
user-invocable: true
argument-hint: <package-name>
argument: package name of an app installed and running on the connected device (com.example.app)
---

# /register

Automate the account registration process for an Android application. This uses UI automation to fill forms, temporary email services for verification, and intelligent form detection to handle different registration flows.

## Instructions

### 1. Perform UI reconnaissance

Take a snapshot of the current app state:

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py snapshot --output-dir workspace/output
```

Read the snapshot and determine:
- Is the app on a login screen, registration screen, or splash screen?
- What kind of registration is offered? Email, phone, social login, or a combination?
- What fields are visible?

### 2. Navigate to the registration screen

If the app is not already on the registration screen, look for sign-up buttons:

```bash
# Try common button labels
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --text "Sign Up"
# or
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --text "Register"
# or
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --text "Create Account"
# or use XPath
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --xpath '//node[contains(@text,"Sign") or contains(@text,"Register") or contains(@text,"Create")]'
```

Take another snapshot to verify navigation succeeded.

### 3. Map the registration form

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py dump
```

Identify all input fields by `resource-id`, `text`, or `content-desc`. Common patterns:
- **Email field**: resource-id contains `email`, `mail`, or `username`.
- **Password field**: `class="android.widget.EditText"` with `password="true"`.
- **Name fields**: `name`, `first_name`, `last_name`, `full_name`.
- **Phone**: `phone`, `mobile`, `tel`.

### 4. Create an identity

#### 4a. Generate an email address

Try temporary mail first:
```bash
tema create
```

Save the email address. If the app blocks temp mail domains, fall back to a Gmail alias:
```bash
tema gmail-alias your.real@gmail.com
```

Note: Gmail aliases forward to the real inbox. The user will need to check manually or set up a filter.

#### 4b. Generate credentials

- **Email**: From the `tema` output.
- **Password**: Generate a strong password (16+ characters, mixed case, digits, symbols).
- **Name**: Generate a plausible name.
- **Username**: Derive from the email prefix.

### 5. Fill the registration form

Fill each field using the UI automation tools:

```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py input --id "email_field" "generated@email.com"
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py input --id "password_field" "GeneratedP@ss123!"
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py input --id "name_field" "Test User"
```

If fields do not have good resource-ids, use text or XPath:
```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py input --text "Email" "generated@email.com"
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --xpath '//node[@class="android.widget.EditText"][1]'
```

Handle special cases:
- **Checkbox** (terms of service): `tap --id "terms_checkbox"` or `tap --text "I agree"`.
- **Date picker**: May need multiple taps.
- **Dropdown/Spinner**: Tap to open, then tap the desired option.
- **CAPTCHA**: Report to the user — cannot be automated.

Submit the form:
```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --text "Sign Up"
# or
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --text "Register"
# or
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py tap --text "Create"
```

### 6. Complete email verification

#### 6a. Wait for the verification email
```bash
tema wait --timeout 120
```

#### 6b. Extract the verification link
```bash
tema verify
```

#### 6c. Open the verification link on the device
```bash
# If it is a deep link or app link
adb shell am start -a android.intent.action.VIEW -d "VERIFICATION_URL"

# If it is a web link that should open in the browser
adb shell am start -a android.intent.action.VIEW -d "VERIFICATION_URL" -p com.android.chrome
```

#### 6d. Verify success
```bash
python ${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/ui_explorer.py snapshot --output-dir workspace/output
```

Check if the app shows a success state or redirects to the main screen.

### 7. Save credentials

Save the account information to `workspace/credentials/$PKG.json`:

```json
{
    "package": "<package_name>",
    "email": "<email>",
    "password": "<password>",
    "username": "<username_if_applicable>",
    "created_at": "<timestamp>",
    "method": "tema|gmail_alias",
    "verified": true,
    "notes": "<any relevant notes>"
}
```

### 8. Handle errors

If any step fails, apply the appropriate fallback:
- **CAPTCHA detected**: Report to the user with a screenshot. Ask for manual intervention.
- **Phone verification required**: Report to the user — phone OTP cannot be automated.
- **Social login only**: Report to the user — no email registration is available.
- **Temp mail blocked**: Fall back to Gmail alias using `tema gmail-alias`.
- **Registration fails**: Take a screenshot, read the error message, and report to the user.
- **Verification email never arrives**: Try Gmail alias. Report timeout if it still fails.

Report to the user: registration success or failure, credentials saved location, any issues encountered, and a screenshot of the final state.

Refer to `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/pytools/` for Python helpers and `${CLAUDE_PLUGIN_ROOT}/skills/android-security/scripts/frida/` for Frida scripts.
