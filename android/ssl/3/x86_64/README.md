# OpenSSL 3 for the x86_64 (emulator) Android build

The TV emulator builds for `x86_64`, and CMake added OpenSSL for armv7 and aarch64 only. The
x86_64 APK therefore carried `libplugins_tls_qopensslbackend` and no `libssl`/`libcrypto`, and
Qt reported on every launch:

```
qt.network.ssl: No TLS backend is available
qt.network.ssl: QSslSocket::connectToHostEncrypted: TLS initialization failed
BackgroundSurface.qml:53: QML QQuickImage: TLS initialization failed
```

Everything network-backed then failed silently: the background image (black home), weather,
prayer times and the country list. The Mi Box worked throughout because armv7 has the libraries.

## The two files here

`libssl_3.so` and `libcrypto_3.so`, built from OpenSSL 3.0.15 with the NDK r27 clang for
android-x86_64, **stripped, and only then** given their final names:

```bash
llvm-strip --strip-unneeded libssl.so libcrypto.so
patchelf --set-soname libcrypto_3.so libcrypto.so
patchelf --set-soname libssl_3.so --replace-needed libcrypto.so libcrypto_3.so libssl.so
```

**Order matters.** `androiddeployqt` strips every library it packages. Stripping a library
whose ELF was already rewritten corrupts `.gnu.version_r` and the device refuses it:

```
dlopen failed: cannot find "k_crl" from verneed[0] in DT_NEEDED list for libcrypto_3.so
```

Shipping them already stripped makes that second strip a no-op, which is why it works now.

Verify after any rebuild: `unzip -l <apk> | grep -E "libssl|libcrypto"` and on the device
`adb logcat -d | grep -c "No functional TLS"` must be 0.
