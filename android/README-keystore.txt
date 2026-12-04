Debug signing key — not shipped
==============================

This package does not contain android/debug.keystore.

The Android toolchain generates its own debug keystore automatically at

    ~/.android/debug.keystore        (alias: androiddebugkey, password: android)

so a normal debug build works with no setup. If you need a *stable* SHA-1 (the Firebase
console registers the debug certificate fingerprint for Google sign-in), create the file
yourself and add that fingerprint in Firebase:

    keytool -genkeypair -v -keystore android/debug.keystore -storepass android \
            -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 \
            -validity 10000 -dname "CN=Android Debug,O=Android,C=US"

Release upload keys are never part of this source tree.
