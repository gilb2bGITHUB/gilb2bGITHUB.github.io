#!/usr/bin/env bash
# Ai Swami Local Build (NRL-2026-1206-LBK) - Linux, SteamOS desktop mode, macOS.
#
# Builds a game, an animation or a video ON THIS DEVICE, shaped for the device
# type in the profile below (computer, handheld, TV, console, phone), then
# makes a local install program and offers to run it.
#
# What it does, in order - it asks before each step and stops if you say no:
#   1. Reads this device's processor, memory, graphics and free disk (read only).
#   2. Downloads the source, only when the source is an https link.
#   3. Builds in a work folder, using only tools already on this device.
#   4. Makes an install program and offers to run it (it asks again before storing).
#
# Render standard 2 (video and animation):
#   - Graphics-chip encoders (NVIDIA, Intel, AMD, Apple, VAAPI) are tried first, in
#     their quality mode; the processor (software) encoder is the last resort.
#     Each one must pass a real test encode on this device before it is used.
#   - HEVC files are 10-bit when this device can encode that.
#   - A source with fewer frames per second than the target keeps its own frame
#     rate, so no frame is shown twice. With smooth = "on" the in-between frames
#     are worked out from the motion instead (slow; can smear fast movement).
#   - If the free Real-ESRGAN enlarger (realesrgan-ncnn-vulkan) is already on this
#     device, the script offers to enlarge small sources with it on the graphics
#     chip. It draws likely detail; that is not detail the source really had.
#   - The finished file is compared with the frames before encoding (SSIM).
#
# What it never does: install or remove software, use administrator rights,
# change system settings, send your files anywhere, or call a paid service.
# Making a picture larger sharpens and resizes it; it cannot add detail that
# the source does not have.
#
# Usage:  bash AiSwami-Local-Build.sh [--source FILE_OR_HTTPS_LINK] [--config FILE]
#           [--check] [--no-install] [--assume-yes] [--work-dir DIR] [--install-dir DIR]
#           [--enlarger PATH_TO_realesrgan-ncnn-vulkan]
#   --check       only measure and show the plan; builds nothing
#   --assume-yes  answer yes to every question (only for runs you start yourself)
set -euo pipefail
VERSION="2.0.0"

# >>> AISWAMI-PROFILE
PROFILE_TEXT=$(cat <<'AISWAMI_PROFILE_END'
schema = "aiswami-local-build/2"
product = "video"
target = "pc"
name = "ai-swami-build"
width = 1920
height = 1080
fps = 30
codec = "h264"
quality = 16
enhance = "auto"
smooth = "off"
source = ""
AISWAMI_PROFILE_END
)
# <<< AISWAMI-PROFILE

SOURCE_ARG=""; CONFIG=""; CHECK=0; ASSUME_YES=0; NO_INSTALL=0; ENLARGER=""
WORK_ROOT="${XDG_CACHE_HOME:-$HOME/.cache}/aiswami-build"; INSTALL_DIR=""

say()  { printf '%s\n' "$*"; }
fail() { printf 'STOPPED: %s\n' "$1" >&2; exit "${2:-1}"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --source)      SOURCE_ARG="${2:?--source needs a file or https link}"; shift 2 ;;
    --config)      CONFIG="${2:?--config needs a file}"; shift 2 ;;
    --work-dir)    WORK_ROOT="${2:?--work-dir needs a folder}"; shift 2 ;;
    --install-dir) INSTALL_DIR="${2:?--install-dir needs a folder}"; shift 2 ;;
    --enlarger)    ENLARGER="${2:?--enlarger needs the path of realesrgan-ncnn-vulkan}"; shift 2 ;;
    --check)       CHECK=1; shift ;;
    --assume-yes)  ASSUME_YES=1; shift ;;
    --no-install)  NO_INSTALL=1; shift ;;
    -h|--help)     sed -n '2,37p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)             fail "Unknown option: $1 (try --help)" 2 ;;
  esac
done

ask() {
  if [ "$ASSUME_YES" = 1 ]; then say "$1 -> yes (this run was started with --assume-yes)"; return 0; fi
  if [ ! -t 0 ]; then say "$1 -> cannot ask (no keyboard attached), so the answer is no."; return 1; fi
  local a=""; read -r -p "$1 [y/N] " a || true
  case "$a" in y|Y|yes|YES|Yes) return 0 ;; *) return 1 ;; esac
}

# ---------- profile ----------
if [ -n "$CONFIG" ]; then
  [ -f "$CONFIG" ] || fail "Config file not found: $CONFIG" 2
  PROFILE_TEXT=$(cat "$CONFIG")
fi
key() {
  printf '%s\n' "$PROFILE_TEXT" | awk -v k="$1" '{
    i = index($0, "="); if (i == 0 || d) next
    n = substr($0, 1, i - 1); gsub(/[ \t]/, "", n)
    if (n == k) { v = substr($0, i + 1); gsub(/^[ \t]+|[ \t\r]+$/, "", v)
      if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2); print v; d = 1 } }'
}
is_int() { case "$1" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }
in_range() { is_int "$1" && [ "$1" -ge "$2" ] && [ "$1" -le "$3" ]; }

PRODUCT=$(key product); TARGET=$(key target); NAME=$(key name)
WIDTH=$(key width); HEIGHT=$(key height); FPS=$(key fps); CODEC=$(key codec); QUALITY=$(key quality)
case "$PRODUCT" in game|animation|video) ;; *) fail "Profile: product must be game, animation or video." 2 ;; esac
case "$TARGET" in pc|handheld|tv|console|phone) ;; *) fail "Profile: target must be pc, handheld, tv, console or phone." 2 ;; esac
case "$CODEC" in h264|hevc) ;; *) fail "Profile: codec must be h264 or hevc." 2 ;; esac
[[ "$NAME" =~ ^[a-z0-9][a-z0-9-]{0,39}$ ]] || fail "Profile: name must be 1-40 lower-case letters, digits or dashes." 2
in_range "$WIDTH" 320 7680   || fail "Profile: width must be 320-7680." 2
in_range "$HEIGHT" 240 7680  || fail "Profile: height must be 240-7680." 2
in_range "$FPS" 12 120       || fail "Profile: fps must be 12-120." 2
in_range "$QUALITY" 12 32    || fail "Profile: quality must be 12-32." 2
ENHANCE=$(key enhance); [ -n "$ENHANCE" ] || ENHANCE=auto
SMOOTH=$(key smooth); [ -n "$SMOOTH" ] || SMOOTH=off
case "$ENHANCE" in auto|off) ;; *) fail "Profile: enhance must be auto or off." 2 ;; esac
case "$SMOOTH" in on|off) ;; *) fail "Profile: smooth must be on or off." 2 ;; esac

SRC="${SOURCE_ARG:-$(key source)}"
case "$SRC" in *[[:space:]]*) [ -e "$SRC" ] || fail "Source link must not contain spaces." 2 ;; esac
case "$SRC" in http://*) fail "Only https links are downloaded. Use an https link or a file on this device." 2 ;; esac
case "$SRC" in https://*) case "$SRC" in *\"*|*\'*|*\`*|*\<*|*\>*|*\\*) fail "Source link has characters that are not allowed." 2 ;; esac ;; esac

case "$TARGET" in
  pc)       TARGET_LABEL="this computer" ;;
  handheld) TARGET_LABEL="a handheld PC (Steam Deck class)" ;;
  tv)       TARGET_LABEL="a TV (file for USB or casting)" ;;
  console)  TARGET_LABEL="a game console (file for its media player)" ;;
  phone)    TARGET_LABEL="a phone or tablet (file to copy over)" ;;
esac

say "Ai Swami Local Build $VERSION"
say "Plan: $PRODUCT \"$NAME\" for $TARGET_LABEL, up to ${WIDTH}x${HEIGHT} at $FPS frames per second."
say ""

# ---------- step 1: measure this device ----------
ask "1/4 Allow this script to read this device's processor, memory, graphics and free disk space? (read only)" \
  || fail "You said no, so nothing was read and nothing was built." 0

CORES=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 0); is_int "$CORES" || CORES=0
MEM_MB=0
if [ -r /proc/meminfo ]; then MEM_MB=$(awk '/^MemTotal:/ {printf "%d", $2 / 1024}' /proc/meminfo)
elif command -v sysctl >/dev/null 2>&1; then b=$(sysctl -n hw.memsize 2>/dev/null || echo 0); is_int "$b" && MEM_MB=$((b / 1048576)); fi
GPU=""
if command -v nvidia-smi >/dev/null 2>&1; then GPU=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>/dev/null | head -n 1 || true); fi
if [ -z "$GPU" ] && command -v lspci >/dev/null 2>&1; then GPU=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -n 1 | sed 's/^[^:]*:[^:]*: //' || true); fi
if [ -z "$GPU" ] && [ "$(uname -s)" = "Darwin" ]; then GPU=$(system_profiler SPDisplaysDataType 2>/dev/null | awk -F': ' '/Chipset Model/ {print $2; exit}' || true); fi
[ -n "$GPU" ] || GPU="not reported by this device"
GPU=$(printf '%s' "$GPU" | tr -d '\000-\037"\\')
mkdir -p "$WORK_ROOT" 2>/dev/null || fail "Cannot create the work folder: $WORK_ROOT"
FREE_MB=$(df -Pk "$WORK_ROOT" 2>/dev/null | awk 'NR==2 {printf "%d", $4 / 1024}'); is_int "${FREE_MB:-}" || FREE_MB=0
SYSTEM=$(uname -s 2>/dev/null || echo unknown)

say "Measured on this device:"
say "  System:      $SYSTEM"
say "  Processor:   $CORES threads"
say "  Memory:      $MEM_MB MB"
say "  Graphics:    $GPU"
say "  Free disk:   $FREE_MB MB in $WORK_ROOT"

# Memory rule: larger pictures need more memory while encoding.
MAX_LONG=7680; LIMIT_WHY=""
if [ "$MEM_MB" -gt 0 ]; then
  if   [ "$MEM_MB" -lt 3500 ];  then MAX_LONG=1280; LIMIT_WHY="under 3.5 GB memory"
  elif [ "$MEM_MB" -lt 7500 ];  then MAX_LONG=1920; LIMIT_WHY="under 7.5 GB memory"
  elif [ "$MEM_MB" -lt 15000 ]; then MAX_LONG=2560; LIMIT_WHY="under 15 GB memory"
  fi
fi
LONG=$WIDTH; [ "$HEIGHT" -gt "$LONG" ] && LONG=$HEIGHT
if [ "$LONG" -gt "$MAX_LONG" ]; then
  WIDTH=$(( WIDTH * MAX_LONG / LONG / 2 * 2 )); HEIGHT=$(( HEIGHT * MAX_LONG / LONG / 2 * 2 ))
  say "  Size lowered to ${WIDTH}x${HEIGHT} because this device has $LIMIT_WHY."
fi

ENCODER="none"; HAVE_FFMPEG=0
if command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; then HAVE_FFMPEG=1; fi
PIX=yuv420p; ENC_MODE=""; ENC_ARGS=(); VAAPI_DEV=""; QA=()
for d in /dev/dri/renderD128 /dev/dri/renderD129; do [ -e "$d" ] && { VAAPI_DEV="$d"; break; }; done
# Test encode of 3 small frames with the very options the build would use.
enc_try() {
  local e=$1 p=$2; shift 2
  local vf="format=$p"
  case "$e" in
    *_vaapi)
      [ -n "$VAAPI_DEV" ] || return 1
      local hp=nv12; [ "$p" = yuv420p10le ] && hp=p010
      ffmpeg -nostdin -hide_banner -loglevel error -vaapi_device "$VAAPI_DEV" -f lavfi -i "testsrc2=s=256x144:r=5" \
        -frames:v 3 -vf "format=$hp,hwupload" -c:v "$e" "$@" -f null - >/dev/null 2>&1; return $? ;;
  esac
  ffmpeg -nostdin -hide_banner -loglevel error -f lavfi -i "testsrc2=s=256x144:r=5" \
    -frames:v 3 -vf "$vf" -c:v "$e" "$@" -f null - >/dev/null 2>&1
}
# Quality mode: the encoder holds picture quality steady and spends the data it needs.
quality_args() {
  local q=$QUALITY sp
  case "$1" in
    libx264) sp=medium; [ "$CORES" -ge 8 ] && sp=slow; QA=(-crf "$q" -preset "$sp") ;;
    libx265) sp=fast; [ "$CORES" -ge 8 ] && sp=medium; QA=(-crf "$q" -preset "$sp" -x265-params log-level=error) ;;
    *_nvenc) QA=(-preset p7 -tune hq -rc vbr -cq "$q" -b:v 0 -rc-lookahead 32 -spatial-aq 1) ;;
    *_qsv)   QA=(-preset veryslow -global_quality "$q" -look_ahead 1) ;;
    *_amf)   QA=(-quality quality -rc cqp -qp_i "$q" -qp_p "$q" -qp_b "$(( q + 2 ))") ;;
    *_videotoolbox) QA=(-q:v "$(( 100 - q * 2 ))") ;;
    *_vaapi) QA=(-rc_mode CQP -qp "$q") ;;
  esac
}
# Fallback for graphics encoders that refuse quality mode: a generous fixed data rate.
rate_args() {
  local br=$(( WIDTH * HEIGHT * FPS / 6000 )); [ "$CODEC" = hevc ] && br=$(( br * 7 / 10 )); [ "$br" -lt 2500 ] && br=2500
  QA=(-b:v "${br}k" -maxrate "$(( br * 3 / 2 ))k" -bufsize "$(( br * 2 ))k")
}
pick_encoder() {
  local list e p pixes
  if [ "$1" = hevc ]; then list="hevc_nvenc hevc_videotoolbox hevc_qsv hevc_amf hevc_vaapi libx265"; pixes="yuv420p10le yuv420p"
  else list="h264_nvenc h264_videotoolbox h264_qsv h264_amf h264_vaapi libx264"; pixes="yuv420p"; fi
  for e in $list; do
    for p in $pixes; do
      quality_args "$e"
      if enc_try "$e" "$p" "${QA[@]}"; then ENCODER="$e"; PIX="$p"; ENC_MODE="steady quality"; ENC_ARGS=("${QA[@]}"); return 0; fi
      case "$e" in libx264|libx265) continue ;; esac
      rate_args
      if enc_try "$e" "$p" "${QA[@]}"; then ENCODER="$e"; PIX="$p"; ENC_MODE="fixed data rate"; ENC_ARGS=("${QA[@]}"); return 0; fi
    done
  done
  return 1
}
if [ "$PRODUCT" != game ]; then
  if [ "$HAVE_FFMPEG" = 0 ]; then
    say ""
    say "This build needs FFmpeg (free, open source) and it is not on this device."
    say "This script does not install software. To add it yourself:"
    say "  Linux:  sudo apt install ffmpeg   (or your system's package tool)"
    say "  macOS:  brew install ffmpeg"
    fail "Install FFmpeg, then run this script again." 3
  fi
  # Each encoder is tried with a 3-frame test; only one that really works is used.
  if ! pick_encoder "$CODEC"; then
    if [ "$CODEC" = hevc ] && pick_encoder h264; then
      say "  No working HEVC encoder here, so H.264 is used instead."; CODEC=h264
    else fail "No working video encoder was found in this FFmpeg." 3; fi
  fi
  case "$ENCODER" in libx264|libx265) ENC_KIND="processor (software)" ;; *) ENC_KIND="graphics hardware" ;; esac
  PIX_LABEL="8-bit"; [ "$PIX" = yuv420p10le ] && PIX_LABEL="10-bit"
  say "  Encoder:     $ENCODER - $ENC_KIND, $ENC_MODE, $PIX_LABEL, confirmed with a test encode"
  if [ -z "$ENLARGER" ] && command -v realesrgan-ncnn-vulkan >/dev/null 2>&1; then ENLARGER=$(command -v realesrgan-ncnn-vulkan); fi
  if [ -n "$ENLARGER" ] && [ ! -x "$ENLARGER" ]; then say "  Enlarger:    $ENLARGER cannot be run, so it is not used."; ENLARGER=""; fi
  if [ "$ENHANCE" = off ]; then say "  Enlarger:    switched off in the plan"
  elif [ -n "$ENLARGER" ]; then say "  Enlarger:    Real-ESRGAN found ($ENLARGER); offered when the source is smaller than the target"
  else say "  Enlarger:    Real-ESRGAN is not on this device (free: github.com/xinntao/Real-ESRGAN, releases). Small sources are resized and sharpened instead."; fi
fi
say ""

if [ "$CHECK" = 1 ]; then say "Check only: nothing was downloaded, built or installed."; exit 0; fi
[ -n "$SRC" ] || fail "No source given. Add --source with a file on this device or an https link." 2

WORK="$WORK_ROOT/$NAME"
# ---------- step 2: source ----------
case "$SRC" in
  https://*)
    command -v curl >/dev/null 2>&1 || fail "curl is needed to download the source and is not on this device." 3
    ask "2/4 Allow downloading the source from $SRC ?" || fail "You said no, so nothing was downloaded or built." 0
    mkdir -p "$WORK/source"
    path="${SRC%%\?*}"; path="${path%%#*}"; ext="${path##*.}"
    if [ "$PRODUCT" = game ]; then ext="html"; else case "$ext" in mp4|mov|webm|mkv|gif|MP4|MOV) ;; *) ext="mp4" ;; esac; fi
    SRC_LOCAL="$WORK/source/source.$ext"
    curl -fL --proto '=https' --proto-redir '=https' --max-filesize 4294967296 --max-time 3600 -sS -o "$SRC_LOCAL" "$SRC" \
      || fail "The download did not finish. Nothing was built."
    say "  Downloaded $(( $(wc -c < "$SRC_LOCAL") / 1024 )) KB."
    ;;
  *)
    [ -e "$SRC" ] || fail "Source not found on this device: $SRC" 2
    say "2/4 Source is already on this device ($SRC); nothing to download."
    SRC_LOCAL="$SRC"
    ;;
esac

# ---------- step 3: build ----------
ask "3/4 Allow building in $WORK ? (uses this device's processor and graphics until it is done)" \
  || fail "You said no, so nothing was built." 0
rm -rf "$WORK/payload" "$WORK/dist"; mkdir -p "$WORK/payload" "$WORK/dist"
START=$(date +%s)
OUT_FILE=""; OUT_DIMS=""; NET_ASSETS=""

AI_USED="none"; OUT_FPS="$FPS"; SSIM="null"; FRAMES_DIR=""
cleanup_frames() { [ -n "$FRAMES_DIR" ] && rm -rf "$FRAMES_DIR"; return 0; }
trap cleanup_frames EXIT

build_video() {
  local in_args sw sh dims vf vf_sw audio_args up=0 src_fps="" nframes=0 is_dir=0 audio_in=0
  if [ -d "$SRC_LOCAL" ]; then
    [ "$PRODUCT" = animation ] || fail "A folder of pictures can only be built as an animation." 2
    local pat first
    if ls "$SRC_LOCAL"/*.png >/dev/null 2>&1; then pat="$SRC_LOCAL/*.png"; first=$(ls "$SRC_LOCAL"/*.png | head -n 1)
    elif ls "$SRC_LOCAL"/*.jpg >/dev/null 2>&1; then pat="$SRC_LOCAL/*.jpg"; first=$(ls "$SRC_LOCAL"/*.jpg | head -n 1)
    else fail "The folder has no .png or .jpg pictures." 2; fi
    in_args=(-framerate "$FPS" -pattern_type glob -i "$pat"); is_dir=1; src_fps="$FPS"
    nframes=$(ls $pat | wc -l | tr -d ' ')
    dims=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$first" 2>/dev/null | head -n 1 || true)
  else
    in_args=(-i "$SRC_LOCAL")
    dims=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$SRC_LOCAL" 2>/dev/null | head -n 1 || true)
    src_fps=$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$SRC_LOCAL" 2>/dev/null | head -n 1 | tr -d ', ' || true)
    case "$src_fps" in */*) ;; *) src_fps="" ;; esac
    local sn="${src_fps%%/*}" sd="${src_fps##*/}"
    if ! is_int "$sn" || ! is_int "$sd" || [ "$sd" -eq 0 ] || [ "$sn" -eq 0 ]; then src_fps=""; fi
    local durs; durs=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SRC_LOCAL" 2>/dev/null | head -n 1 || true)
    [ -n "$src_fps" ] && nframes=$(awk -v d="${durs:-0}" -v n="$sn" -v m="$sd" 'BEGIN {printf "%d", d * n / m + 0.5}')
  fi
  sw="${dims%%x*}"; sh="${dims##*x}"; sh="${sh%%x*}"
  is_int "$sw" && is_int "$sh" || fail "The source is not a picture sequence or video this FFmpeg can read."
  say "  Source picture: ${sw}x${sh}$( [ -n "$src_fps" ] && [ "$is_dir" = 0 ] && echo ", $src_fps frames per second" )"
  # Upright sources keep their shape: the size box is turned to match.
  if [ "$sh" -gt "$sw" ] && [ "$WIDTH" -gt "$HEIGHT" ]; then local t=$WIDTH; WIDTH=$HEIGHT; HEIGHT=$t; fi
  local sl=$sw tl=$WIDTH; [ "$sh" -gt "$sl" ] && sl=$sh; [ "$HEIGHT" -gt "$tl" ] && tl=$HEIGHT
  [ "$tl" -gt "$sl" ] && up=1

  # ----- optional: enlarge with Real-ESRGAN on this device's graphics chip -----
  if [ "$up" = 1 ] && [ "$ENHANCE" = auto ] && [ -n "$ENLARGER" ] && [ "$nframes" -gt 0 ] && [ $(( tl * 100 / sl )) -ge 130 ]; then
    local sc=2; [ $(( tl * 10 / sl )) -gt 20 ] && sc=3; [ $(( tl * 10 / sl )) -gt 30 ] && sc=4
    local need_mb=$(( nframes * sw * sh * (sc * sc + 1) * 3 / 1048576 * 7 / 10 + 64 ))
    local where="$WORK/frames" where_label="disk" avail_mb=0
    # Fast cache: frames go to memory when that leaves at least half of the free memory untouched.
    if [ -d /dev/shm ] && [ -w /dev/shm ] && [ -r /proc/meminfo ]; then
      avail_mb=$(awk '/^MemAvailable:/ {printf "%d", $2 / 1024}' /proc/meminfo); is_int "${avail_mb:-}" || avail_mb=0
      if [ "$need_mb" -lt $(( avail_mb / 2 )) ]; then where="/dev/shm/aiswami-build-$$"; where_label="memory (fast cache)"; fi
    fi
    if [ "$where_label" = disk ] && [ "$FREE_MB" -gt 0 ] && [ "$need_mb" -gt "$FREE_MB" ]; then
      say "  Real-ESRGAN is skipped: it needs about $need_mb MB for $nframes frames and only $FREE_MB MB is free."
    elif ask "3b/4 Allow enlarging $nframes frames ${sc}x with Real-ESRGAN? (uses the graphics chip hard, about $need_mb MB of $where_label, and can take a long time; it draws likely detail, not real detail)"; then
      FRAMES_DIR="$where"; rm -rf "$FRAMES_DIR"; mkdir -p "$FRAMES_DIR/in" "$FRAMES_DIR/up"
      local ai_ok=1 t0; t0=$(date +%s)
      ffmpeg -nostdin -y -hide_banner -loglevel error "${in_args[@]}" -map 0:v:0 -fps_mode passthrough "$FRAMES_DIR/in/%07d.png" || ai_ok=0
      if [ "$ai_ok" = 1 ]; then "$ENLARGER" -i "$FRAMES_DIR/in" -o "$FRAMES_DIR/up" -n realesr-animevideov3 -s "$sc" -f png >/dev/null 2>&1 || ai_ok=0; fi
      local got_in got_up; got_in=$(ls "$FRAMES_DIR/in" | wc -l | tr -d ' '); got_up=$(ls "$FRAMES_DIR/up" | wc -l | tr -d ' ')
      if [ "$ai_ok" = 1 ] && [ "$got_in" -gt 0 ] && [ "$got_in" = "$got_up" ]; then
        AI_USED="Real-ESRGAN ${sc}x"
        say "  Real-ESRGAN enlarged $got_up frames in $(( $(date +%s) - t0 )) s."
        if [ "$is_dir" = 1 ]; then in_args=(-framerate "$FPS" -i "$FRAMES_DIR/up/%07d.png")
        else in_args=(-framerate "$src_fps" -i "$FRAMES_DIR/up/%07d.png" -i "$SRC_LOCAL"); audio_in=1; fi
      else
        say "  Real-ESRGAN did not finish ($got_up of $got_in frames), so the source is resized and sharpened instead."
        cleanup_frames; FRAMES_DIR=""
      fi
    else
      say "  Real-ESRGAN not used; the source is resized and sharpened instead."
    fi
  fi

  vf="scale=w=$WIDTH:h=$HEIGHT:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos+accurate_rnd+full_chroma_int"
  if [ "$up" = 1 ] && [ "$AI_USED" = none ]; then vf="$vf,unsharp=5:5:0.5:5:5:0.0"; say "  The source is smaller than the target: it is resized and sharpened (no new detail is created)."; fi
  # Frame rate: never show a frame twice. A slower source keeps its own rate unless smooth is on.
  if [ "$is_dir" = 0 ] && [ -n "$src_fps" ]; then
    local sn="${src_fps%%/*}" sd="${src_fps##*/}"
    if [ $(( sn )) -lt $(( FPS * sd )) ]; then
      if [ "$SMOOTH" = on ]; then
        vf="$vf,minterpolate=fps=$FPS:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1"
        say "  Smooth motion: in-between frames are worked out to reach $FPS frames per second (slow, one processor thread)."
      else
        OUT_FPS="$src_fps"; say "  The source has $src_fps frames per second, so the file keeps that rate (no frame is shown twice)."
      fi
    else vf="$vf,fps=$FPS"; fi
  else vf="$vf,fps=$FPS"; fi
  vf_sw="$vf,format=$PIX"
  local pre=()
  case "$ENCODER" in
    *_vaapi) local hp=nv12; [ "$PIX" = yuv420p10le ] && hp=p010; vf="$vf,format=$hp,hwupload"; pre=(-vaapi_device "$VAAPI_DEV") ;;
    *) vf="$vf_sw" ;;
  esac
  local enc_args=(-c:v "$ENCODER" "${ENC_ARGS[@]}")
  [ "$CODEC" = hevc ] && enc_args+=(-tag:v hvc1)
  if [ "$PRODUCT" = video ]; then audio_args=(-map 0:v:0 -map "$audio_in:a?" -c:a aac -b:a 192k); else audio_args=(-map 0:v:0 -an); fi
  OUT_FILE="$WORK/payload/$NAME.mp4"
  ffmpeg -nostdin -y -hide_banner -loglevel error ${pre[@]+"${pre[@]}"} "${in_args[@]}" -vf "$vf" "${enc_args[@]}" "${audio_args[@]}" \
    -movflags +faststart "$OUT_FILE" || fail "FFmpeg could not finish the build."
  OUT_DIMS=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$OUT_FILE" | head -n 1)
  local dur; dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT_FILE" | head -n 1)
  ffmpeg -nostdin -y -hide_banner -loglevel error -ss "$(awk -v d="${dur:-0}" 'BEGIN {printf "%.2f", d / 2}')" -i "$OUT_FILE" \
    -frames:v 1 "$WORK/payload/preview.png" || true
  # Measured check: how close the finished file is to the frames before encoding (first 10 seconds; 1.0 = identical).
  if [ "$SMOOTH" != on ] || [ "$OUT_FPS" != "$FPS" ]; then
    local m
    m=$(ffmpeg -nostdin -hide_banner -t 10 -i "$OUT_FILE" -t 10 "${in_args[@]}" \
      -filter_complex "[1:v]$vf_sw[r];[0:v]format=$PIX[o];[o][r]ssim" -an -f null - 2>&1 | sed -n 's/.*All:\([0-9.]*\).*/\1/p' | tail -n 1 || true)
    case "$m" in 0.*|1.*) SSIM="$m"; say "  Checked: the finished file matches the frames before encoding at $m (SSIM, 1.0 = identical)." ;; esac
  fi
  cleanup_frames; FRAMES_DIR=""
}

build_game() {
  [ -f "$SRC_LOCAL" ] || fail "A game source must be one .html file." 2
  local size; size=$(wc -c < "$SRC_LOCAL")
  [ "$size" -le 104857600 ] || fail "The game file is larger than 100 MB." 2
  grep -qiE '<html|<!doctype|<canvas|<script' "$SRC_LOCAL" || fail "The source does not look like a web game (.html) file." 2
  cp "$SRC_LOCAL" "$WORK/payload/index.html"
  OUT_FILE="$WORK/payload/index.html"; OUT_DIMS="${WIDTH}x${HEIGHT} window"
  NET_ASSETS=$(grep -oE '(src|href)="https://[^"]+"' "$SRC_LOCAL" | sed -E 's/^(src|href)="//; s/"$//' | sort -u | head -n 20 || true)
  local full=""; case "$TARGET" in handheld|tv|console) full=" --start-fullscreen" ;; esac
  cat > "$WORK/payload/play.sh" <<PLAY_EOF
#!/usr/bin/env bash
# Starts "$NAME" in its own window, using a browser already on this device.
# The two graphics switches ask the browser for the stronger graphics chip; the browser decides.
DIR="\$(cd "\$(dirname "\$0")" && pwd)"
for b in google-chrome chromium chromium-browser microsoft-edge brave-browser; do
  if command -v "\$b" >/dev/null 2>&1; then exec "\$b" --app="file://\$DIR/index.html" --window-size=$WIDTH,$HEIGHT$full --force_high_performance_gpu --enable-gpu-rasterization; fi
done
if [ -d "/Applications/Google Chrome.app" ]; then exec open -na "Google Chrome" --args --app="file://\$DIR/index.html" --window-size=$WIDTH,$HEIGHT$full --force_high_performance_gpu --enable-gpu-rasterization; fi
if command -v xdg-open >/dev/null 2>&1; then exec xdg-open "\$DIR/index.html"; fi
exec open "\$DIR/index.html"
PLAY_EOF
  chmod +x "$WORK/payload/play.sh"
}

if [ "$PRODUCT" = game ]; then build_game; else build_video; fi
BUILD_SECONDS=$(( $(date +%s) - START ))
OUT_KB=$(( $(wc -c < "$OUT_FILE") / 1024 ))
if command -v sha256sum >/dev/null 2>&1; then OUT_SHA=$(sha256sum "$OUT_FILE" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then OUT_SHA=$(shasum -a 256 "$OUT_FILE" | awk '{print $1}')
else OUT_SHA="not computed"; fi

{
  say "Ai Swami local build: $NAME ($PRODUCT), shaped for $TARGET_LABEL."
  say ""
  case "$PRODUCT:$TARGET" in
    game:pc|game:handheld) say "Start the game with play.sh (or the menu entry, if you allowed one)." ;;
    game:*) say "TVs, consoles and phones cannot run this installer. Open the game's Ai Swami play link in that device's web browser; this folder is a copy for a computer." ;;
    *:pc|*:handheld) say "Open $NAME.mp4 with any video player on this device." ;;
    *:tv) say "Copy $NAME.mp4 to a USB stick (exFAT) and open it with the TV's media player, or cast it. Check your TV's manual if the file does not play." ;;
    *:console) say "Copy $NAME.mp4 to a USB stick and open it with the console's media player app." ;;
    *:phone) say "Copy $NAME.mp4 to the phone or tablet (cable, AirDrop or your cloud folder)." ;;
  esac
  if [ -n "$NET_ASSETS" ]; then say ""; say "This game loads these parts from the internet each time it starts:"; printf '%s\n' "$NET_ASSETS" | sed 's/^/  /'; fi
} > "$WORK/payload/README.txt"

cat > "$WORK/payload/aiswami-build.json" <<MANIFEST_EOF
{
  "schema": "aiswami-local-build/2", "renderStandard": 2,
  "name": "$NAME", "product": "$PRODUCT", "target": "$TARGET",
  "output": "$(basename "$OUT_FILE")", "outputSize": "$OUT_DIMS", "outputKb": $OUT_KB, "sha256": "$OUT_SHA",
  "fps": "$( [ "$PRODUCT" = game ] && echo "$FPS" || echo "$OUT_FPS" )", "pixelFormat": "$( [ "$PRODUCT" = game ] && echo none || echo "$PIX" )", "encoderMode": "$( [ "$PRODUCT" = game ] && echo none || echo "$ENC_MODE" )",
  "enlarger": "$AI_USED", "smooth": "$SMOOTH", "matchToSourceSsim": $SSIM,
  "codec": "$( [ "$PRODUCT" = game ] && echo none || echo "$CODEC" )", "encoder": "$ENCODER",
  "buildSeconds": $BUILD_SECONDS,
  "measured": { "system": "$SYSTEM", "threads": $CORES, "memoryMb": $MEM_MB, "graphics": "$GPU" },
  "builtAtUtc": "$(date -u +%Y-%m-%dT%H:%M:%SZ)", "builder": "AiSwami-Local-Build.sh $VERSION"
}
MANIFEST_EOF

say "  Built $(basename "$OUT_FILE"): $OUT_DIMS, $OUT_KB KB, in $BUILD_SECONDS s."
[ -z "$NET_ASSETS" ] || say "  Note: this game loads $(printf '%s\n' "$NET_ASSETS" | wc -l | tr -d ' ') part(s) from the internet when it starts (listed in README.txt)."

# ---------- install program ----------
case "$TARGET" in
  pc|handheld) DEFAULT_DIR_TEXT="\$HOME/.local/share/AiSwami/builds/$NAME" ;;
  *)           DEFAULT_DIR_TEXT="\$HOME/AiSwami-Export/$NAME" ;;
esac
INSTALLER="$WORK/dist/install-$NAME.sh"
tar -C "$WORK/payload" -czf "$WORK/payload.tar.gz" .
{
  cat <<INSTALLER_HEAD
#!/usr/bin/env bash
# Ai Swami local install program for "$NAME" ($PRODUCT, shaped for: $TARGET).
# Made on this device by AiSwami-Local-Build.sh $VERSION. Usage: bash install-$NAME.sh [--dir FOLDER] [--assume-yes]
set -euo pipefail
NAME="$NAME"; PRODUCT="$PRODUCT"; TARGET="$TARGET"; DIR="$DEFAULT_DIR_TEXT"
INSTALLER_HEAD
  cat <<'INSTALLER_BODY'
YES=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="${2:?--dir needs a folder}"; shift 2 ;;
    --assume-yes) YES=1; shift ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
ask() {
  if [ "$YES" = 1 ]; then echo "$1 -> yes (--assume-yes)"; return 0; fi
  if [ ! -t 0 ]; then echo "$1 -> cannot ask, so the answer is no."; return 1; fi
  local a=""; read -r -p "$1 [y/N] " a || true
  case "$a" in y|Y|yes|YES|Yes) return 0 ;; *) return 1 ;; esac
}
case "$DIR" in ""|"/") echo "Refusing to install into that folder." >&2; exit 2 ;; esac
ask "Allow storing \"$NAME\" in $DIR ? (no administrator rights are used)" || { echo "Nothing was installed."; exit 0; }
mkdir -p "$DIR"
LINE=$(awk '/^__AISWAMI_PAYLOAD__$/ {print NR + 1; exit 0}' "$0")
tail -n +"$LINE" "$0" | tar -xzf - -C "$DIR"
[ -f "$DIR/play.sh" ] && chmod +x "$DIR/play.sh"
if [ "$PRODUCT" = game ] && [ "$(uname -s)" = "Linux" ] && { [ "$TARGET" = pc ] || [ "$TARGET" = handheld ]; }; then
  if ask "Also add \"$NAME\" to this device's application menu?"; then
    APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"; mkdir -p "$APPS"
    printf '[Desktop Entry]\nType=Application\nName=%s (Ai Swami)\nExec="%s/play.sh"\nTerminal=false\nCategories=Game;\n' "$NAME" "$DIR" > "$APPS/aiswami-$NAME.desktop"
    echo "Menu entry added: $APPS/aiswami-$NAME.desktop"
  fi
fi
echo "Installed in: $DIR"
echo "Read $DIR/README.txt for how to use it. To remove it, delete that folder."
exit 0
__AISWAMI_PAYLOAD__
INSTALLER_BODY
  cat "$WORK/payload.tar.gz"
} > "$INSTALLER"
chmod +x "$INSTALLER"; rm -f "$WORK/payload.tar.gz"
say "  Install program made: $INSTALLER"
say ""

# ---------- step 4: install ----------
if [ "$NO_INSTALL" = 1 ]; then say "4/4 Install skipped (--no-install). Run the install program yourself when you want."; exit 0; fi
if ask "4/4 Run the install program now? (it asks once more before it stores anything)"; then
  args=(); [ -n "$INSTALL_DIR" ] && args+=(--dir "$INSTALL_DIR"); [ "$ASSUME_YES" = 1 ] && args+=(--assume-yes)
  bash "$INSTALLER" ${args[@]+"${args[@]}"}
else
  say "Not installed. The install program stays at: $INSTALLER"
fi
