#!/bin/bash
#
# YT Downloader installer for macOS. Run it with:
#
#   curl -fsSL https://raw.githubusercontent.com/wnzel/yt-downloader/main/install.sh | bash
#
# No admin password, no Homebrew, no Python. It downloads:
#   yt-dlp  (github.com/yt-dlp/yt-dlp)            the downloader
#   ffmpeg  (ffmpeg.martin-riedl.de)              converts to MP3 / WAV / MP4
#   deno    (github.com/denoland/deno)            yt-dlp needs it for YouTube
# into ~/Library/Application Support/YT Downloader, then adds a
# "YT Downloader" app to Applications and the Dock.
#
# Running it again reinstalls everything fresh (handy if something breaks).
#
# For testing from a local copy of the repo:
#   YTD_SRC=/path/to/repo YTD_HOME=/tmp/ytd YTD_APPS=/tmp/apps YTD_NO_DOCK=1 bash install.sh

# Everything is inside main() so that `curl … | bash` reads the whole
# script before running any of it.
main() {
  set -euo pipefail

  local REPO="wnzel/yt-downloader"
  local BRANCH="main"
  local RAW="https://raw.githubusercontent.com/$REPO/$BRANCH"

  local APP_NAME="YT Downloader"
  local APP_DIR="${YTD_HOME:-$HOME/Library/Application Support/$APP_NAME}"
  local BIN="$APP_DIR/bin"
  local OUT="$HOME/Downloads/$APP_NAME"
  local SRC="${YTD_SRC:-}"

  local BOLD=$'\033[1m' DIM=$'\033[2m' RED=$'\033[31m' GRN=$'\033[32m' RST=$'\033[0m'
  step() { printf '\n%s%s%s\n' "$BOLD" "$*" "$RST"; }
  ok()   { printf '%s✓ %s%s\n' "$GRN" "$*" "$RST"; }
  fail() {
    printf '\n%s✗ %s%s\n' "$RED" "$*" "$RST"
    printf 'Check your internet connection and run the install line again.\n\n'
    exit 1
  }
  fetch() {  # url dest
    curl -fL --retry 3 --connect-timeout 20 --progress-bar -o "$2" "$1"
  }
  # Get a file from the repo, or from YTD_SRC when testing locally.
  repo_file() {  # name dest
    if [ -n "$SRC" ]; then cp "$SRC/$1" "$2"; else curl -fsSL --retry 3 -o "$2" "$RAW/$1"; fi
  }

  [ "$(uname -s)" = "Darwin" ] || fail "This installer is for Macs only."

  local ARCH DENO_ARCH
  if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
    ARCH="arm64";  DENO_ARCH="aarch64"   # Apple Silicon (M1, M2, M3…)
  else
    ARCH="amd64";  DENO_ARCH="x86_64"    # Intel
  fi

  # Global (not local) so the EXIT trap can still see it.
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT

  printf '\n%s▼  Installing YT Downloader%s\n' "$BOLD" "$RST"
  printf '%s   About 150 MB to download. This takes a minute or two.%s\n' "$DIM" "$RST"

  mkdir -p "$BIN"
  # The first write to Downloads may make macOS ask to let Terminal
  # access the Downloads folder. Click Allow.
  mkdir -p "$OUT" 2>/dev/null || true

  # 1. yt-dlp: one self-contained file, works on Intel and Apple Silicon.
  step "1/4  Downloading yt-dlp (the downloader)…"
  fetch "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_macos" "$TMP/yt-dlp" \
    || fail "Couldn't download yt-dlp."
  chmod 755 "$TMP/yt-dlp"
  mv -f "$TMP/yt-dlp" "$BIN/yt-dlp"

  # 2. ffmpeg + ffprobe: static builds. Prefer the latest release,
  #    fall back to the latest snapshot if no release exists for this Mac.
  step "2/4  Downloading ffmpeg (turns videos into MP3 / WAV / MP4)…"
  local tool channel url found
  for tool in ffmpeg ffprobe; do
    url=""
    for channel in release snapshot; do
      if curl -fsIL --max-time 20 -o /dev/null \
           "https://ffmpeg.martin-riedl.de/redirect/latest/macos/$ARCH/$channel/$tool.zip"; then
        url="https://ffmpeg.martin-riedl.de/redirect/latest/macos/$ARCH/$channel/$tool.zip"
        break
      fi
    done
    [ -n "$url" ] || fail "Couldn't find $tool for this Mac."
    fetch "$url" "$TMP/$tool.zip" || fail "Couldn't download $tool."
    mkdir -p "$TMP/$tool"
    unzip -o -q "$TMP/$tool.zip" -d "$TMP/$tool" || fail "Couldn't unpack $tool."
    found=$(find "$TMP/$tool" -type f -name "$tool" | head -n 1)
    [ -n "$found" ] || fail "Couldn't find $tool inside the download."
    chmod 755 "$found"
    mv -f "$found" "$BIN/$tool"
  done

  # 3. deno: yt-dlp uses it to solve YouTube's JavaScript challenges.
  step "3/4  Downloading Deno (needed for YouTube)…"
  fetch "https://github.com/denoland/deno/releases/latest/download/deno-$DENO_ARCH-apple-darwin.zip" "$TMP/deno.zip" \
    || fail "Couldn't download Deno."
  mkdir -p "$TMP/deno"
  unzip -o -q "$TMP/deno.zip" -d "$TMP/deno" || fail "Couldn't unpack Deno."
  chmod 755 "$TMP/deno/deno"
  mv -f "$TMP/deno/deno" "$BIN/deno"

  # 4. The menu, the uninstaller and the app you click on.
  step "4/4  Setting up the app…"
  repo_file ytdl.command "$TMP/ytdl.command" || fail "Couldn't download the menu."
  repo_file uninstall.sh "$TMP/uninstall.sh" || fail "Couldn't download the uninstaller."
  chmod 755 "$TMP/ytdl.command" "$TMP/uninstall.sh"
  mv -f "$TMP/ytdl.command" "$APP_DIR/ytdl.command"
  mv -f "$TMP/uninstall.sh" "$APP_DIR/uninstall.sh"
  touch "$APP_DIR/.last-update"   # everything is fresh; skip the first weekly check

  # Put the app in /Applications if we can write there (normal for the
  # Mac's owner), otherwise in ~/Applications. Never asks for a password.
  local APPS="${YTD_APPS:-}"
  if [ -z "$APPS" ]; then
    if [ -w /Applications ]; then APPS="/Applications"; else APPS="$HOME/Applications"; fi
  fi
  mkdir -p "$APPS"
  local APP="$APPS/$APP_NAME.app"

  # Remove any copy in the other location so there's only one.
  if [ -z "${YTD_APPS:-}" ]; then
    rm -rf "/Applications/$APP_NAME.app" "$HOME/Applications/$APP_NAME.app" 2>/dev/null || true
  fi
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

  cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>               <string>YT Downloader</string>
  <key>CFBundleDisplayName</key>        <string>YT Downloader</string>
  <key>CFBundleIdentifier</key>         <string>io.github.wnzel.yt-downloader</string>
  <key>CFBundleVersion</key>            <string>1.0</string>
  <key>CFBundleShortVersionString</key> <string>1.0</string>
  <key>CFBundlePackageType</key>        <string>APPL</string>
  <key>CFBundleExecutable</key>         <string>launcher</string>
  <key>CFBundleIconFile</key>           <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>     <string>10.15</string>
</dict>
</plist>
PLIST

  # Clicking the app opens the menu in a Terminal window.
  {
    echo '#!/bin/bash'
    printf 'exec open -a Terminal %q\n' "$APP_DIR/ytdl.command"
  } > "$APP/Contents/MacOS/launcher"
  chmod 755 "$APP/Contents/MacOS/launcher"

  # App icon (optional; a plain icon is fine if this fails).
  repo_file assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns" 2>/dev/null \
    || cp /System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/DownloadsFolder.icns \
          "$APP/Contents/Resources/AppIcon.icns" 2>/dev/null \
    || true
  touch "$APP"

  # Quick check that the tools actually run on this Mac.
  printf '%s   Checking everything works (first run can take a few seconds)…%s\n' "$DIM" "$RST"
  "$BIN/yt-dlp" --version >/dev/null 2>&1 || fail "yt-dlp won't start on this Mac."
  "$BIN/ffmpeg" -version  >/dev/null 2>&1 || fail "ffmpeg won't start on this Mac."
  "$BIN/deno" --version   >/dev/null 2>&1 \
    || printf '   (Deno won'\''t start on this Mac; some YouTube videos may not download.)\n'
  ok "Tools are working."

  # Add to the Dock (once).
  if [ -z "${YTD_NO_DOCK:-}" ]; then
    local dock
    dock=$(defaults read com.apple.dock persistent-apps 2>/dev/null || true)
    case "$dock" in
      *"YT Downloader.app"*|*"YT%20Downloader.app"*) ;;   # already there
      *)
        if defaults write com.apple.dock persistent-apps -array-add \
             "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>$APP</string><key>_CFURLStringType</key><integer>0</integer></dict></dict></dict>"; then
          killall Dock 2>/dev/null || true
          ok "Added YT Downloader to your Dock."
        fi
        ;;
    esac
  fi

  printf '\n%s%s✓ All done!%s\n\n' "$BOLD" "$GRN" "$RST"
  echo "  Open it any time from the Dock, or from $APPS."
  echo "  Your files will go to Downloads › $APP_NAME."
  echo
  if [ -z "${YTD_NO_OPEN:-}" ]; then
    echo "  Opening it now…"
    echo
    open "$APP"
  fi
}

main "$@"
