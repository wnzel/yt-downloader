#!/bin/bash
#
# YT Downloader: a tiny menu around yt-dlp for macOS.
# Paste a link, pick MP3 / WAV / MP4, done.
#
# install.sh puts this file in ~/Library/Application Support/YT Downloader/
# and the "YT Downloader" app opens it in Terminal.
# Written for the bash that ships with macOS (3.2).

REPO="wnzel/yt-downloader"
BRANCH="main"
RAW="https://raw.githubusercontent.com/$REPO/$BRANCH"

APP_NAME="YT Downloader"
APP_DIR="${YTD_HOME:-$HOME/Library/Application Support/$APP_NAME}"
BIN="$APP_DIR/bin"
OUT="${YTD_OUT:-$HOME/Downloads/$APP_NAME}"
SELF="$APP_DIR/ytdl.command"
STAMP="$APP_DIR/.last-update"

# yt-dlp looks for deno on PATH; YouTube needs it.
export PATH="$BIN:$PATH"

# ---------- look and feel ----------
if [ -t 1 ]; then
  BOLD=$'\033[1m' DIM=$'\033[2m' RED=$'\033[31m' GRN=$'\033[32m' YEL=$'\033[33m' RST=$'\033[0m'
else
  BOLD='' DIM='' RED='' GRN='' YEL='' RST=''
fi

ok()   { printf '%s✓ %s%s\n' "$GRN" "$*" "$RST"; }
warn() { printf '%s! %s%s\n' "$YEL" "$*" "$RST"; }
err()  { printf '%s✗ %s%s\n' "$RED" "$*" "$RST"; }

banner() {
  if [ -t 1 ]; then
    printf '\033]0;%s\007' "$APP_NAME"   # window title
    clear
  fi
  printf '\n%s  ▼  %s%s\n' "$BOLD" "$APP_NAME" "$RST"
  printf '%s     MP3 · WAV · MP4. Files go to Downloads › %s%s\n' "$DIM" "$APP_NAME" "$RST"
  printf '%s     Tip: already copied a link? Just press Return.%s\n' "$DIM" "$RST"
}

menu_hint() {
  printf '\n%sPaste a link (⌘V) and press Return.%s\n' "$BOLD" "$RST"
  printf '%s  u = update    o = open downloads folder    q = quit%s\n' "$DIM" "$RST"
}

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# Trim spaces and any quotes or <> around a pasted link.
clean() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  s="${s#[\"\'<]}"
  s="${s%[\"\'>]}"
  printf '%s' "$s"
}

is_link() {
  case "$1" in
    http://*|https://*|www.*|youtu.be/*|youtube.com/*|m.youtube.com/*|music.youtube.com/*) return 0 ;;
    *) return 1 ;;
  esac
}

# ---------- updates ----------

# Fetch the newest copy of this menu from GitHub.
# Returns 0 only if a newer copy was installed.
refresh_menu() {
  local new="$APP_DIR/.ytdl.command.new"
  if curl -fsSL --max-time 20 "$RAW/ytdl.command" -o "$new" 2>/dev/null &&
     head -n 1 "$new" | grep -q '^#!/bin/bash' &&
     bash -n "$new" 2>/dev/null &&
     ! cmp -s "$new" "$SELF"; then
    chmod 755 "$new" && mv -f "$new" "$SELF" && return 0
  fi
  rm -f "$new"
  return 1
}

update() {
  printf '\n%sUpdating…%s\n' "$BOLD" "$RST"
  if "$BIN/yt-dlp" -U; then
    ok "Download engine is up to date."
  else
    warn "Couldn't update the download engine. Are you online?"
  fi
  touch "$STAMP" 2>/dev/null
  if refresh_menu; then
    ok "Menu updated. Restarting…"
    sleep 1
    exec "$SELF"
  fi
  ok "Menu is up to date."
}

# Once a week, update quietly on launch. YouTube changes often,
# and an old yt-dlp is the #1 reason downloads stop working.
weekly_update() {
  if [ ! -f "$STAMP" ] || [ -n "$(find "$STAMP" -mtime +6 2>/dev/null)" ]; then
    printf '%s     Checking for updates…%s\n' "$DIM" "$RST"
    "$BIN/yt-dlp" -U >/dev/null 2>&1
    touch "$STAMP" 2>/dev/null
    if refresh_menu; then exec "$SELF"; fi
  fi
}

# ---------- downloading ----------

download() {  # $1 = link, $2 = mp3 | wav | mp4
  local url="$1" kind="$2" marker status found
  local CANCELLED=''

  mkdir -p "$OUT" || { err "Can't write to $OUT"; return 1; }
  marker="$APP_DIR/.marker"
  : > "$marker"

  local args=(
    --no-playlist                       # a link inside a playlist = just that video
    --paths "$OUT"
    --output "%(title).180B.%(ext)s"
    --ffmpeg-location "$BIN"
    --no-mtime                          # newest downloads show up first in Finder
  )
  case "$kind" in
    mp3) args+=(--extract-audio --audio-format mp3 --audio-quality 0
                --embed-metadata --embed-thumbnail) ;;
    wav) args+=(--extract-audio --audio-format wav) ;;
    mp4) # H.264 + AAC so it plays in QuickTime, Photos, iMovie, iPhone…
         args+=(--format "bv*+ba/b"
                --format-sort "vcodec:h264,lang,quality,res,fps,hdr:12,acodec:aac"
                --merge-output-format mp4 --remux-video mp4
                --embed-metadata) ;;
  esac

  printf '\n%sDownloading %s…%s %s(Ctrl+C to cancel)%s\n\n' \
    "$BOLD" "$(printf '%s' "$kind" | tr '[:lower:]' '[:upper:]')" "$RST" "$DIM" "$RST"

  # Ctrl+C stops the download but keeps the app open.
  trap 'CANCELLED=1' INT
  "$BIN/yt-dlp" "${args[@]}" -- "$url"
  status=$?
  trap - INT
  echo

  if [ -n "$CANCELLED" ]; then
    warn "Cancelled."
  elif [ "$status" -eq 0 ]; then
    found=$(find "$OUT" -maxdepth 1 -type f -newer "$marker" \
              ! -name '*.part' ! -name '*.ytdl' ! -name '.*' 2>/dev/null | tail -n 1)
    if [ -n "$found" ]; then
      ok "Saved: $(basename "$found")"
    else
      ok "You already have this one. It's in your folder."
    fi
    printf '%s  Folder: Downloads › %s   (type o to open it)%s\n' "$DIM" "$APP_NAME" "$RST"
  else
    err "That download didn't work."
    echo "  • Check the link is right and the video isn't private or age-restricted."
    echo "  • Type u and press Return to update, then try again."
  fi
  rm -f "$marker"
}

choose_and_download() {  # $1 = link
  local url="$1" c
  printf '\n%sWhat do you want?%s\n' "$BOLD" "$RST"
  echo "  1) MP3   audio (music, podcasts)"
  echo "  2) WAV   audio, full quality (bigger files)"
  echo "  3) MP4   video"
  while :; do
    read -r -p "Type 1, 2 or 3 and press Return (just Return = cancel): " c || return
    c=$(clean "$c")
    case "$c" in
      1) download "$url" mp3; return ;;
      2) download "$url" wav; return ;;
      3) download "$url" mp4; return ;;
      "") warn "Cancelled."; return ;;
      *) warn "Please type 1, 2 or 3." ;;
    esac
  done
}

uninstall() {
  printf '\n%sRemove YT Downloader from this Mac?%s Your downloaded files are kept.\n' "$BOLD" "$RST"
  local ans
  read -r -p "Type yes to remove it: " ans
  if [ "$(lower "$(clean "$ans")")" = "yes" ]; then
    if [ -f "$APP_DIR/uninstall.sh" ]; then
      bash "$APP_DIR/uninstall.sh"
    else
      curl -fsSL "$RAW/uninstall.sh" | bash
    fi
    exit 0
  fi
  ok "Okay, nothing was removed."
}

# ---------- main loop ----------

main() {
  banner

  if [ ! -x "$BIN/yt-dlp" ]; then
    echo
    err "YT Downloader isn't fully installed."
    echo "Paste this into Terminal and press Return to fix it:"
    echo
    echo "  curl -fsSL $RAW/install.sh | bash"
    echo
    exit 1
  fi

  weekly_update
  mkdir -p "$OUT" 2>/dev/null

  local line cmd clip
  while :; do
    menu_hint
    if ! read -e -r -p "> " line; then echo; break; fi
    line=$(clean "$line")
    cmd=$(lower "$line")

    case "$cmd" in
      q|quit|exit) break ;;
      u|update) update ;;
      o|open) mkdir -p "$OUT"; open "$OUT"; ok "Opened Downloads › $APP_NAME." ;;
      uninstall) uninstall ;;
      "")
        clip=$(clean "$(pbpaste 2>/dev/null | head -n 1)")
        if is_link "$clip"; then
          printf '%sUsing the link you copied:%s %s\n' "$DIM" "$RST" "$clip"
          choose_and_download "$clip"
        fi
        ;;
      *)
        if is_link "$line"; then
          choose_and_download "$line"
        else
          warn "That doesn't look like a link. Copy the video's address, then paste it here."
        fi
        ;;
    esac
  done

  echo
  ok "Bye! You can close this window now."
}

main "$@"
