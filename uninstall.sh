#!/bin/bash
#
# Removes YT Downloader from this Mac. Downloaded files are kept.
#
#   curl -fsSL https://raw.githubusercontent.com/wnzel/yt-downloader/main/uninstall.sh | bash
#
# (Or type "uninstall" in the app.)

# Remove every Dock tile that points at the app.
# Works on an exported copy, then imports it back, so macOS's
# preferences cache doesn't undo the change.
# $1 = an exported Dock plist; returns 0 if anything was removed.
dock_strip() {
  local plist="$1" i=0 url changed=1
  local PB=/usr/libexec/PlistBuddy
  while "$PB" -c "Print :persistent-apps:$i" "$plist" >/dev/null 2>&1; do
    url=$("$PB" -c "Print :persistent-apps:$i:tile-data:file-data:_CFURLString" "$plist" 2>/dev/null || true)
    case "$url" in
      *"YT Downloader.app"*|*"YT%20Downloader.app"*)
        "$PB" -c "Delete :persistent-apps:$i" "$plist" && changed=0 ;;
      *) i=$((i + 1)) ;;
    esac
  done
  return $changed
}

main() {
  local APP_NAME="YT Downloader"
  local APP_DIR="${YTD_HOME:-$HOME/Library/Application Support/$APP_NAME}"

  rm -rf "/Applications/$APP_NAME.app" "$HOME/Applications/$APP_NAME.app" "$APP_DIR"

  local tmp
  tmp=$(mktemp) || tmp=""
  if [ -n "$tmp" ] && defaults export com.apple.dock "$tmp" 2>/dev/null; then
    if dock_strip "$tmp"; then
      defaults import com.apple.dock "$tmp" && killall Dock 2>/dev/null
    fi
  fi
  [ -n "$tmp" ] && rm -f "$tmp"

  printf '\n\033[32m✓ YT Downloader has been removed.\033[0m\n'
  echo "  Your downloaded files are still in Downloads › $APP_NAME."
  echo
}

# Only run when executed, so dock_strip can be tested on its own.
if [ "${YTD_UNINSTALL_LIB:-}" != "1" ]; then main "$@"; fi
