#!/bin/sh
# Install the 3 post-boot macOS components built on GitHub Actions xcode-27:
#   - audio   : /Library/Audio/Plug-Ins/HAL/X1EAudio.driver
#   - video   : /usr/local/libexec/x1e-vt-encoderd + /Library/LaunchDaemons/com.x1e.vt-encoderd.plist
#   - display : /usr/local/libexec/{x1e-dp0d, x1e-display-ready.sh} + /Library/LaunchDaemons/{org.x1e.dp0.plist, org.x1e.display-ready.plist}
#
# Run on the Yoga Slim 7x inside macOS:
#   sudo sh ./install-postboot.sh --all
#   sudo sh ./install-postboot.sh --audio --video --display
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: Please run with sudo." >&2
  exit 1
fi

DO_AUDIO=0
DO_VIDEO=0
DO_DISPLAY=0

if [ "$#" -eq 0 ]; then
  echo "Usage: sudo sh $0 [--all | --audio | --video | --display]" >&2
  exit 2
fi

for arg in "$@"; do
  case "$arg" in
    --all)     DO_AUDIO=1; DO_VIDEO=1; DO_DISPLAY=1 ;;
    --audio)   DO_AUDIO=1 ;;
    --video)   DO_VIDEO=1 ;;
    --display) DO_DISPLAY=1 ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: sudo sh $0 [--all | --audio | --video | --display]" >&2
      exit 2
      ;;
  esac
done

echo "==> Verifying SHA256SUMS..."
(cd "$SCRIPT_DIR" && shasum -a 256 -c SHA256SUMS)

mkdir -p /usr/local/libexec /Library/LaunchDaemons /Library/Audio/Plug-Ins/HAL

if [ "$DO_AUDIO" -eq 1 ]; then
  echo "==> Installing X1EAudio.driver (CoreAudio HAL)..."
  DST="/Library/Audio/Plug-Ins/HAL/X1EAudio.driver"
  TMP="/Library/Audio/Plug-Ins/HAL/.X1EAudio.driver.new"
  rm -rf "$TMP"
  cp -R "$SCRIPT_DIR/audio/X1EAudio.driver" "$TMP"
  chown -R root:wheel "$TMP"
  chmod -R go-w "$TMP"
  codesign --verify --deep --strict "$TMP" || codesign --force --sign - --timestamp=none "$TMP"
  rm -rf "$DST"
  mv "$TMP" "$DST"
  killall coreaudiod 2>/dev/null || true
  echo "OK: Installed $DST"
fi

if [ "$DO_VIDEO" -eq 1 ]; then
  echo "==> Installing x1e-vt-encoderd (4K VideoToolbox daemon)..."
  BIN="/usr/local/libexec/x1e-vt-encoderd"
  PLIST="/Library/LaunchDaemons/com.x1e.vt-encoderd.plist"
  launchctl bootout system/com.x1e.vt-encoderd 2>/dev/null || true
  install -o root -g wheel -m 0755 "$SCRIPT_DIR/video/x1e-vt-encoderd" "$BIN"
  install -o root -g wheel -m 0644 "$SCRIPT_DIR/video/com.x1e.vt-encoderd.plist" "$PLIST"
  codesign --verify --strict "$BIN" || codesign --force --sign - "$BIN"
  launchctl bootstrap system "$PLIST"
  echo "OK: Installed & bootstrapped com.x1e.vt-encoderd"
fi

if [ "$DO_DISPLAY" -eq 1 ]; then
  echo "==> Installing x1e-dp0d & x1e-display-ready (USB-C DP / touch display)..."
  launchctl bootout system/org.x1e.dp0 2>/dev/null || true
  launchctl bootout system/org.x1e.display-ready 2>/dev/null || true
  install -o root -g wheel -m 0755 "$SCRIPT_DIR/display/x1e-dp0d" /usr/local/libexec/x1e-dp0d
  install -o root -g wheel -m 0755 "$SCRIPT_DIR/display/x1e-display-ready.sh" /usr/local/libexec/x1e-display-ready.sh
  install -o root -g wheel -m 0644 "$SCRIPT_DIR/display/org.x1e.dp0.plist" /Library/LaunchDaemons/org.x1e.dp0.plist
  install -o root -g wheel -m 0644 "$SCRIPT_DIR/display/org.x1e.display-ready.plist" /Library/LaunchDaemons/org.x1e.display-ready.plist
  codesign --verify --strict /usr/local/libexec/x1e-dp0d || codesign --force --sign - /usr/local/libexec/x1e-dp0d
  launchctl bootstrap system /Library/LaunchDaemons/org.x1e.dp0.plist
  launchctl bootstrap system /Library/LaunchDaemons/org.x1e.display-ready.plist
  echo "OK: Installed & bootstrapped org.x1e.dp0 and org.x1e.display-ready"
fi

echo "==> Done."
