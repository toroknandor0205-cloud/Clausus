#!/usr/bin/env bash
set -euo pipefail

rm -rf android
flutter create . --platforms=android --project-name clausus --org com.clausus

sed -i 's|distributionUrl=.*|distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-all.zip|' \
  android/gradle/wrapper/gradle-wrapper.properties

# Enable core library desugaring for flutter_local_notifications
APP_GRADLE=android/app/build.gradle.kts

if ! grep -q 'isCoreLibraryDesugaringEnabled' "$APP_GRADLE"; then
  awk '
    /android \{/ && !done {
      print
      print "    compileOptions {"
      print "        isCoreLibraryDesugaringEnabled = true"
      print "        sourceCompatibility = JavaVersion.VERSION_17"
      print "        targetCompatibility = JavaVersion.VERSION_17"
      print "    }"
      done=1
      next
    }
    { print }
  ' "$APP_GRADLE" > "$APP_GRADLE.tmp" && mv "$APP_GRADLE.tmp" "$APP_GRADLE"
fi

if ! grep -q 'coreLibraryDesugaring' "$APP_GRADLE"; then
  cat >> "$APP_GRADLE" << 'EOF'

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
EOF
fi

# Patch AndroidManifest: permissions + app label
python3 << 'PY'
import re
path = "android/app/src/main/AndroidManifest.xml"
with open(path) as f:
    content = f.read()

if "xmlns:tools" not in content:
    content = content.replace(
        'xmlns:android="http://schemas.android.com/apk/res/android"',
        'xmlns:android="http://schemas.android.com/apk/res/android"\n    xmlns:tools="http://schemas.android.com/tools"',
        1,
    )

perms = """
    <uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" tools:ignore="ProtectedPermissions" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" tools:ignore="QueryAllPackagesPermission" />
"""

if "PACKAGE_USAGE_STATS" not in content:
    content = re.sub(r"(<application\b)", perms + r"\1", content, count=1)

content = re.sub(r'android:label="[^"]*"', 'android:label="Clausus"', content, count=1)

with open(path, "w") as f:
    f.write(content)
print("AndroidManifest patched")
PY

echo "=== Ready ==="
