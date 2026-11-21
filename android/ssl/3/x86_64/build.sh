#!/usr/bin/env bash
# Build OpenSSL 3 for android-x86_64 into this directory.
# NDK r27 has no gcc wrapper: the clang cross-compilers must be named explicitly.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
NDK=${ANDROID_NDK_ROOT:-/srv/android/ndk/27.2.12479018}
TC=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin
API=${ANDROID_API:-34}
VER=${OPENSSL_VER:-3.0.15}
TMP=${TMPDIR:-/tmp}/openssl-$VER
[ -d "$TMP" ] || { curl -sSL -o /tmp/openssl-$VER.tar.gz \
  "https://github.com/openssl/openssl/releases/download/openssl-$VER/openssl-$VER.tar.gz"
  mkdir -p "$TMP"; tar xzf /tmp/openssl-$VER.tar.gz -C "$(dirname "$TMP")"; }
cd "$TMP"
./Configure android-x86_64 -D__ANDROID_API__=$API \
  CC=$TC/x86_64-linux-android$API-clang CXX=$TC/x86_64-linux-android$API-clang++ \
  AR=$TC/llvm-ar RANLIB=$TC/llvm-ranlib --prefix="$TMP/out"
make -j"$(nproc)"
make install_sw
# SONAME must be libssl_3.so / libcrypto_3.so, and libssl's NEEDED must be libcrypto_3.so:
# Android already has system libssl.so/libcrypto.so, which is why Qt uses the _3 names.
cp "$TMP/out/lib/libcrypto.so" "$HERE/libcrypto_3.so"
cp "$TMP/out/lib/libssl.so"    "$HERE/libssl_3.so"
echo "IMPORTANT: do not strip these, and do not patch their sonames after linking — see README."
ls -l "$HERE"/lib*_3.so
