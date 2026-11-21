# OpenSSL 3 for the x86_64 (emulator) Android build

The TV emulator (`momos_tv`, android-36 google-tv x86_64) is the only x86_64 target, and it
was the only ABI with no OpenSSL in the APK. Qt shipped `libplugins_tls_qopensslbackend` and
`libQt6Network` but no `libssl`/`libcrypto`, so at runtime every encrypted request failed:

```
qt.network.ssl: No TLS backend is available
qt.network.ssl: QSslSocket::connectToHostEncrypted: TLS initialization failed
BackgroundSurface.qml:53: QML QQuickImage: TLS initialization failed
```

Consequence: the background image never loaded (a black home screen), the weather widget had
no data, the prayer times were empty and the country list failed — while the Mi Box worked,
because its armv7 build does carry the libraries (`android/ssl/3/arm/`).

## Build them (one run per machine, ~10 min)

`build.sh` in this directory builds OpenSSL 3.0.15 with the NDK's clang for
`android-x86_64` and writes `libssl_3.so` and `libcrypto_3.so` here.

**The one trap:** Qt's `androiddeployqt` strips the libraries it packages, and stripping a
library whose `SONAME`/`DT_NEEDED` were rewritten afterwards (patchelf) corrupts its
`.gnu.version_r` table. The device then refuses to load it with:

```
dlopen failed: cannot find "k_crl" from verneed[0] in DT_NEEDED list for libcrypto_3.so
```

So the sonames have to come from the linker at build time, not from a later patch. Until that
build script is finished, the working artefact is produced by appending the two `.so` files to
the APK and re-signing it (`zipalign -p 4` then `apksigner`), which skips the strip step; that
combination is verified on the emulator: TLS failures 24 → 0 and the wallpaper loads.

## Why this is not a vendor blunder

`CMakeLists.txt` adds these libraries per ABI, and the x86_64 branch simply did not exist —
armv7 and aarch64 were covered because the box and the Mac builds were. The emulator is the
first x86_64 target this project has had.
