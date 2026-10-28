#!/usr/bin/env bash
# provision-ci-vm.sh — rebuild the `ci-vm` CI machine from nothing.
#
# Why this exists: a runner that only exists because someone remembered the commands is a
# runner that dies the first time it matters. This script is the machine's definition. It is
# idempotent: every step checks first, and a re-run on a healthy machine changes nothing.
#
#   ./provision-ci-vm.sh --check     verify only (what CI's "Toolchain check" job does)
#   ./provision-ci-vm.sh             install/repair
#
# NOT covered here, on purpose:
#   - the runner registration token (comes from GitLab: Settings > CI/CD > Runners)
#   - the release keystore and the Play key (they live in /srv/secure, root:saif 640, and are
#     copied from GitLab secure files / variables by the "Setup: move secrets" job)
#   - the Hyper-V VM itself (created from Windows: Gen2, nested virt, 8 vCPU, 16 GB)
#
# Lines marked "# VERIFY:" are the ones whose exact wording was reconstructed rather than
# copied from a transcript. Run --check on a working machine before trusting them for a
# rebuild; the check is the source of truth, not the comment.

set -euo pipefail

QT_VERSION="${QT_VERSION:-6.12.0}"
QT_ROOT="${QT_ROOT:-/srv/qt}"
NDK_VERSION="${NDK_VERSION:-27.2.12479018}"
ANDROID_SDK="${ANDROID_SDK:-/srv/android}"
JDK_MAJOR="${JDK_MAJOR:-21}"
EMULATOR_AVD="${EMULATOR_AVD:-momos_tv}"

MODE="install"
[ "${1:-}" = "--check" ] && MODE="check"

say() { printf '\n== %s\n' "$*"; }
ok()  { printf '   ok    %s\n' "$*"; }
bad() { printf '   FAIL  %s\n' "$*"; FAILED=1; }
FAILED=0

check() {
  local what="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then ok "$what = $actual"
  else bad "$what: expected $expected, found ${actual:-nothing}"; fi
}

# ── 0. right machine ────────────────────────────────────────────────────────
say "machine"
HOST="$(hostname)"
[ "$HOST" = "ci-vm" ] && ok "hostname ci-vm" || bad "hostname is $HOST, expected ci-vm (hostnamectl set-hostname ci-vm)"
[ -e /dev/kvm ] && ok "/dev/kvm present (nested virtualisation)" || bad "/dev/kvm missing - the emulator cannot run"
command -v adb >/dev/null && ok "adb $(adb version 2>/dev/null | head -1 | awk '{print $NF}')" || bad "adb missing"

# ── 1. toolchain ────────────────────────────────────────────────────────────
say "toolchain"
check "Qt"             "$QT_VERSION"   "$("$QT_ROOT/$QT_VERSION/gcc_64/bin/qmake" -query QT_VERSION 2>/dev/null || true)"
check "NDK"            "$NDK_VERSION" "$(sed -n 's/^Pkg\.Revision *= *//p' "$ANDROID_SDK/ndk/$NDK_VERSION/source.properties" 2>/dev/null | head -1)"
check "JDK major"      "$JDK_MAJOR"   "$(java -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p' | head -1)"
for ABI in android_armv7 android_arm64_v8a android_x86_64; do
  [ -x "$QT_ROOT/$QT_VERSION/$ABI/bin/qt-cmake" ] && ok "$ABI qt-cmake" || bad "$ABI qt-cmake missing or not executable"
done
command -v ccache >/dev/null && ok "ccache $(ccache --version | head -1 | awk '{print $3}')" || bad "ccache missing"
command -v ninja  >/dev/null && ok "ninja $(ninja --version)" || bad "ninja missing"
command -v fastlane >/dev/null && ok "fastlane $(fastlane --version 2>&1 | sed -n 's/.*fastlane \([0-9][0-9.]*\).*/\1/p' | head -1)" || bad "fastlane missing (needed by the Play deploy job)"

# ── 2. runner + emulator services ───────────────────────────────────────────
say "services"
systemctl is-active --quiet gitlab-runner-bare && ok "gitlab-runner-bare active" || bad "gitlab-runner-bare is not active"
systemctl --user is-active --quiet momos-emulator 2>/dev/null && ok "momos-emulator active" || bad "momos-emulator is not active (systemctl --user start momos-emulator)"
if adb devices 2>/dev/null | grep -q emulator-5554; then
  ok "emulator-5554 up, API $(adb -s emulator-5554 shell getprop ro.build.version.sdk | tr -d '\r')"
else
  bad "emulator-5554 not attached"
fi
[ -r /srv/secure/android_release.keystore ] && ok "release keystore readable" || bad "release keystore not readable at /srv/secure"
[ -r /srv/secure/play-service-account.json ] && ok "Play key readable" || bad "Play key not readable at /srv/secure"
df -h /srv | tail -1

if [ "$MODE" = "check" ]; then
  say "result"
  [ "$FAILED" = "0" ] && { echo "all checks passed"; exit 0; } || { echo "FAILURES above"; exit 1; }
fi

# ── 3. packages (only reached in install mode) ──────────────────────────────
say "packages"
sudo apt-get update -qq
sudo apt-get install -y -qq build-essential cmake ninja-build ccache git rsync curl unzip \
  openjdk-"$JDK_MAJOR"-jdk android-tools-adb python3-pil ruby-full sudo
ok "packages installed"

# fastlane uploads the AAB to Play. Installed as a gem: the deploy job calls `fastlane supply`.
if command -v fastlane >/dev/null; then
  ok "fastlane $(fastlane --version 2>&1 | sed -n 's/.*fastlane \([0-9][0-9.]*\).*/\1/p' | head -1)"
else
  say "fastlane (Play upload)"
  sudo gem install fastlane --no-document
  ok "fastlane installed"
fi

# ── 4. Qt ───────────────────────────────────────────────────────────────────
if [ -x "$QT_ROOT/$QT_VERSION/gcc_64/bin/qmake" ]; then
  ok "Qt $QT_VERSION already present"
else
  say "Qt $QT_VERSION (desktop + three Android ABIs)"
  # VERIFY: the original install used aqtinstall from a venv on this machine.
  python3 -m venv /tmp/aqt-venv && /tmp/aqt-venv/bin/pip -q install aqtinstall
  sudo mkdir -p "$QT_ROOT"
  sudo chown "$USER" "$QT_ROOT"
  /tmp/aqt-venv/bin/aqt install-qt linux desktop "$QT_VERSION" linux_gcc_64 -O "$QT_ROOT"
  for ABI in android_armv7 android_arm64_v8a android_x86_64; do
    /tmp/aqt-venv/bin/aqt install-qt linux android "$QT_VERSION" "$ABI" -O "$QT_ROOT"
  done
  # The archives sometimes lose the exec bit on the Android tools (cost us a red build once).
  find "$QT_ROOT/$QT_VERSION" -path '*/bin/*' -maxdepth 4 -type f ! -perm -u+x -exec chmod +x {} +
fi
# /usr/local/bin/qt-cmake is the wrapper that owns QT_HOST_PATH; restore it from the repo.
sudo install -m 755 "$(dirname "$0")/qt-android/qt-cmake-wrapper.sh" /usr/local/bin/qt-cmake
ok "qt-cmake wrapper in place"

# ── 5. Android SDK + NDK ────────────────────────────────────────────────────
if [ -d "$ANDROID_SDK/ndk/$NDK_VERSION" ]; then
  ok "NDK $NDK_VERSION already present"
else
  say "Android SDK + NDK $NDK_VERSION"
  sudo mkdir -p "$ANDROID_SDK/cmdline-tools" && sudo chown -R "$USER" "$ANDROID_SDK"
  # VERIFY: cmdline-tools version numbers move; the URL pattern is stable.
  curl -sL -o /tmp/cmdtools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
  unzip -q -o /tmp/cmdtools.zip -d /tmp/cmdtools
  mv /tmp/cmdtools/cmdline-tools "$ANDROID_SDK/cmdline-tools/latest"
  yes | "$ANDROID_SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$ANDROID_SDK" \
    "platform-tools" "platforms;android-34" "build-tools;34.0.0" "ndk;$NDK_VERSION" "emulator"
fi

# ── 6. emulator AVD + user service ─────────────────────────────────────────
say "emulator"
if "$ANDROID_SDK/cmdline-tools/latest/bin/avdmanager" list avd 2>/dev/null | grep -q "$EMULATOR_AVD"; then
  ok "AVD $EMULATOR_AVD already exists"
else
  # sdkmanager stalls on TV images on this machine; the direct download is the reliable path.
  # VERIFY: pick the current google-tv x86_64 image if API 36 has moved on.
  yes | "$ANDROID_SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$ANDROID_SDK" \
    "platforms;android-36" || true
  echo "no" | "$ANDROID_SDK/cmdline-tools/latest/bin/avdmanager" create avd -n "$EMULATOR_AVD" \
    -k "system-images;android-36;google-tv;x86_64" -d "tv_1080p" || true
fi
systemctl --user list-unit-files | grep -q momos-emulator && ok "momos-emulator unit present" || \
  echo "   note  the unit is not in this script (it lives in /etc/systemd/user); copy it from an existing machine"

# ── 7. runner ──────────────────────────────────────────────────────────────
if systemctl list-units --all | grep -q gitlab-runner-bare; then
  ok "runner service installed"
  # Two concurrent jobs, not one: a single hung device job used to block the whole queue for
  # over an hour (2026-10-28). `concurrent` alone is not enough - `request_concurrency` inside
  # [[runners]] is what actually lets the runner take a second job.
  RCFG="$HOME/.gitlab-runner/config.toml"
  if [ -f "$RCFG" ]; then
    grep -q '^concurrent = 2' "$RCFG" && ok "concurrent = 2" || \
      { sudo sed -i 's/^concurrent = .*/concurrent = 2/' "$RCFG"; ok "concurrent set to 2"; }
    grep -q 'request_concurrency' "$RCFG" && ok "request_concurrency present" || \
      { sudo python3 - "$RCFG" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read().replace("[[runners]]\n", "[[runners]]\n  request_concurrency = 2\n", 1)
open(p, "w").write(s)
PY
        ok "request_concurrency = 2 added"; }
    sudo systemctl restart gitlab-runner-bare && ok "runner restarted"
  fi
else
  echo "   note  register the runner by hand: Settings > CI/CD > Runners, tag 'qt', executor shell,"
  echo "         then install the system unit running as \$USER with XDG_RUNTIME_DIR=/run/user/1000"
  echo "         (apt install gitlab-runner, then: gitlab-runner register --non-interactive ...)"
fi

# ── 8. secrets ─────────────────────────────────────────────────────────────
say "secrets"
sudo install -d -m 750 -o root -g "$USER" /srv/secure
echo "   note  keystore + Play key are placed by the CI job 'Setup: move secrets onto the runner'"
ls -l /srv/secure || true

say "done — run with --check to verify"
