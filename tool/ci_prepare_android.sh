#!/usr/bin/env bash
set -euo pipefail

rm -rf android
flutter create . --platforms=android --project-name clausus --org com.clausus

sed -i 's|distributionUrl=.*|distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-all.zip|' \
  android/gradle/wrapper/gradle-wrapper.properties

# Enable core library desugaring for flutter_local_notifications
APP_GRADLE=android/app/build.gradle.kts

if ! grep -q 'isCoreLibraryDesugaringEnabled' "$APP_GRADLE"; then
  # Insert compileOptions block after "android {"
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

echo "=== android/app/build.gradle.kts ==="
cat "$APP_GRADLE"
echo "=== gradle-wrapper.properties ==="
cat android/gradle/wrapper/gradle-wrapper.properties
