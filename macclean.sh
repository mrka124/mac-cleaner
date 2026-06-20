#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-help}"
TARGET="${2:-all}"
YES=false
DRY_RUN=false
TOTAL_BYTES=0
TOTAL_CLEANABLE_BYTES=0

for arg in "$@"; do
  [[ "$arg" == "--yes" ]] && YES=true
  [[ "$arg" == "--dry-run" ]] && DRY_RUN=true
done

size() {
  [[ -e "$1" ]] && du -sh "$1" 2>/dev/null | awk '{print $1}' || echo "0B"
}

bytes() {
  [[ -e "$1" ]] && du -sk "$1" 2>/dev/null | awk '{print $1 * 1024}' || echo 0
}

human_size() {
  local bytes="$1"
  awk -v b="$bytes" '
    BEGIN {
      split("B KB MB GB TB", u)
      i=1
      while (b >= 1024 && i < 5) {
        b /= 1024
        i++
      }
      printf "%.2f %s", b, u[i]
    }
  '
}

scan_path() {
  local name="$1"
  local path="$2"
  local b
  b="$(bytes "$path")"
  TOTAL_BYTES=$((TOTAL_BYTES + b))
  printf "%-35s %10s  %s\n" "$name" "$(human_size "$b")" "$path"
}

scan_cleanable_path() {
  local name="$1"
  local path="$2"
  local b
  b="$(bytes "$path")"
  TOTAL_BYTES=$((TOTAL_BYTES + b))
  TOTAL_CLEANABLE_BYTES=$((TOTAL_CLEANABLE_BYTES + b))
  printf "%-35s %10s  %s\n" "$name" "$(human_size "$b")" "$path"
}

delete_path() {
  local path="$1"

  [[ ! -e "$path" ]] && return

  echo "Delete: $path ($(size "$path"))"

  if [[ "$DRY_RUN" == true ]]; then
    return
  fi

  if [[ "$YES" != true ]]; then
    read -rp "Xoá thật? [y/N] " confirm
    [[ "$confirm" != "y" && "$confirm" != "Y" ]] && return
  fi

  rm -rf -- "$path"
}

scan() {
  TOTAL_BYTES=0
  TOTAL_CLEANABLE_BYTES=0

  echo "=== Common junk ==="
  scan_cleanable_path "User Logs" "$HOME/Library/Logs"
  scan_cleanable_path "Trash" "$HOME/.Trash"
  scan_cleanable_path "User Caches" "$HOME/Library/Caches"

  echo
  echo "=== Xcode ==="
  scan_cleanable_path "Xcode DerivedData" "$HOME/Library/Developer/Xcode/DerivedData"
  scan_cleanable_path "CoreSimulator Caches" "$HOME/Library/Developer/CoreSimulator/Caches"
  scan_cleanable_path "Xcode Products" "$HOME/Library/Developer/Xcode/Products"
  scan_cleanable_path "Xcode UserData Previews" "$HOME/Library/Developer/Xcode/UserData/Previews"
  scan_cleanable_path "Xcode Documentation Cache" "$HOME/Library/Developer/Xcode/DocumentationCache"
  scan_path "Xcode Archives Reference" "$HOME/Library/Developer/Xcode/Archives"
  scan_path "Xcode iOS DeviceSupport Reference" "$HOME/Library/Developer/Xcode/iOS DeviceSupport"
  scan_path "CoreSimulator Devices Reference" "$HOME/Library/Developer/CoreSimulator/Devices"

  echo
  echo "=== Android Studio / Gradle ==="
  scan_cleanable_path "Gradle Caches" "$HOME/.gradle/caches"
  scan_cleanable_path "Gradle Daemon" "$HOME/.gradle/daemon"
  scan_cleanable_path "Android Build Cache" "$HOME/.android/build-cache"
  scan_cleanable_path "Android SDK Temp" "$HOME/Library/Android/sdk/temp"
  scan_cleanable_path "Android Emulator Cache" "$HOME/.android/cache"
  scan_cleanable_path "Android Studio Logs" "$HOME/Library/Logs/Google"
  scan_cleanable_path "Kotlin Daemon" "$HOME/Library/Application Support/kotlin"
  scan_path "Android Studio Caches Reference" "$HOME/Library/Caches/Google"
  scan_path "Android AVD Snapshots Reference" "$HOME/.android/avd"

  echo
  echo "=== Dev tools ==="
  scan_cleanable_path "Homebrew Cache" "$HOME/Library/Caches/Homebrew"
  scan_cleanable_path "npm Cache" "$HOME/.npm"
  scan_cleanable_path "Yarn Cache" "$HOME/Library/Caches/Yarn"
  scan_cleanable_path "pnpm Store" "$HOME/Library/pnpm/store"
  scan_cleanable_path "CocoaPods Cache" "$HOME/Library/Caches/CocoaPods"
  scan_cleanable_path "SwiftPM Cache" "$HOME/Library/Caches/org.swift.swiftpm"
  scan_cleanable_path "pip Cache" "$HOME/Library/Caches/pip"
  scan_cleanable_path "Go Build Cache" "$HOME/Library/Caches/go-build"
  scan_cleanable_path "Go Mod Cache" "$HOME/go/pkg/mod"
  scan_cleanable_path "Rust Cargo Registry" "$HOME/.cargo/registry"
  scan_cleanable_path "Rust Cargo Git" "$HOME/.cargo/git"
  scan_cleanable_path "Composer Cache" "$HOME/Library/Caches/composer"
  scan_cleanable_path "Maven Cache" "$HOME/.m2/repository"
  scan_cleanable_path "VSCode Cache" "$HOME/Library/Application Support/Code/Cache"
  scan_cleanable_path "VSCode CachedData" "$HOME/Library/Application Support/Code/CachedData"
  scan_cleanable_path "Chrome Cache" "$HOME/Library/Caches/Google/Chrome"
  scan_cleanable_path "Slack Cache" "$HOME/Library/Application Support/Slack/Cache"
  scan_path "Docker Data Reference" "$HOME/Library/Containers/com.docker.docker"

  echo
  echo "=============================================="
  printf "%-35s %10s\n" "TOTAL SCANNED" "$(human_size "$TOTAL_BYTES")"
  printf "%-35s %10s\n" "TOTAL CLEANABLE" "$(human_size "$TOTAL_CLEANABLE_BYTES")"
}

clean_common() {
  delete_path "$HOME/Library/Logs"
  delete_path "$HOME/.Trash"
  delete_path "$HOME/Library/Caches"
}

clean_xcode() {
  delete_path "$HOME/Library/Developer/Xcode/DerivedData"
  delete_path "$HOME/Library/Developer/CoreSimulator/Caches"
  delete_path "$HOME/Library/Developer/Xcode/Products"
  delete_path "$HOME/Library/Developer/Xcode/UserData/Previews"
  delete_path "$HOME/Library/Developer/Xcode/DocumentationCache"

  if command -v xcrun >/dev/null 2>&1; then
    echo "Clean unavailable simulators..."
    [[ "$DRY_RUN" == false ]] && xcrun simctl delete unavailable || true
  fi
}

clean_android() {
  delete_path "$HOME/.gradle/caches"
  delete_path "$HOME/.gradle/daemon"
  delete_path "$HOME/.android/build-cache"
  delete_path "$HOME/Library/Android/sdk/temp"
  delete_path "$HOME/.android/cache"
  delete_path "$HOME/Library/Logs/Google"
  delete_path "$HOME/Library/Application Support/kotlin"
}

clean_dev() {
  delete_path "$HOME/.npm"
  delete_path "$HOME/Library/Caches/Yarn"
  delete_path "$HOME/Library/pnpm/store"
  delete_path "$HOME/Library/Caches/CocoaPods"
  delete_path "$HOME/Library/Caches/org.swift.swiftpm"
  delete_path "$HOME/Library/Caches/pip"
  delete_path "$HOME/Library/Caches/go-build"
  delete_path "$HOME/go/pkg/mod"
  delete_path "$HOME/.cargo/registry"
  delete_path "$HOME/.cargo/git"
  delete_path "$HOME/Library/Caches/composer"
  delete_path "$HOME/.m2/repository"
  delete_path "$HOME/Library/Application Support/Code/Cache"
  delete_path "$HOME/Library/Application Support/Code/CachedData"
  delete_path "$HOME/Library/Caches/Google/Chrome"
  delete_path "$HOME/Library/Application Support/Slack/Cache"

  if command -v brew >/dev/null 2>&1; then
    if [[ "$(id -u)" -eq 0 ]]; then
        echo "Skip Homebrew cleanup (running as root)"
    else
        echo "Run: brew cleanup -s"
        [[ "$DRY_RUN" == false ]] && brew cleanup -s || true
    fi
  fi

  if command -v docker >/dev/null 2>&1; then
    echo "Docker cleanup..."
    if [[ "$DRY_RUN" == false ]]; then
      docker system prune -f
      docker builder prune -f
    fi
  fi
}

clean_pycache() {
  echo "Cleaning Python __pycache__..."

  if [[ "$DRY_RUN" == true ]]; then
    find "$HOME" \
      -path "$HOME/Library" -prune -o \
      -name "__pycache__" \
      -type d \
      -print 2>/dev/null
  else
    find "$HOME" \
      -path "$HOME/Library" -prune -o \
      -name "__pycache__" \
      -type d \
      -exec rm -rf {} + 2>/dev/null
  fi
}

clean_archives() {
  echo "CẢNH BÁO: Xcode Archives có thể cần để upload/debug app cũ."
  delete_path "$HOME/Library/Developer/Xcode/Archives"
}

analyze_large_folders() {
  echo "=== Largest folders in Home ==="
  du -hd 1 "$HOME" 2>/dev/null | sort -hr | head -30

  echo
  echo "=== Largest folders in ~/Library ==="
  du -hd 1 "$HOME/Library" 2>/dev/null | sort -hr | head -30

  echo
  echo "=== Largest folders in ~/Library/Application Support ==="
  du -hd 1 "$HOME/Library/Application Support" 2>/dev/null | sort -hr | head -30

  echo
  echo "=== Largest folders in ~/Library/Developer ==="
  du -hd 1 "$HOME/Library/Developer" 2>/dev/null | sort -hr | head -30

  echo
  echo "=== Largest Applications ==="
  du -sh /Applications/* 2>/dev/null | sort -hr | head -30

  echo
  echo "=== Largest hidden folders in Home ==="
  du -sh "$HOME"/.[!.]* "$HOME"/..?* 2>/dev/null | sort -hr | head -30
}

help() {
  cat <<EOF
macclean.sh - Mac cleaner CLI

Usage:
  ./macclean.sh scan
  ./macclean.sh analyze
  ./macclean.sh clean common --dry-run
  ./macclean.sh clean xcode --dry-run
  ./macclean.sh clean android --dry-run
  ./macclean.sh clean dev --dry-run
  ./macclean.sh clean pycache --dry-run
  ./macclean.sh clean all --dry-run
  ./macclean.sh clean all --yes
  ./macclean.sh clean archives --yes

Targets:
  common    Logs, Trash
  xcode     DerivedData, simulator cache, Xcode cache
  android   Gradle cache, Android build cache, Kotlin daemon
  dev       npm/yarn/pnpm/cocoapods/swiftpm/brew/docker
  pycache   Python __pycache__
  archives  Xcode Archives, xoá cẩn thận
  all       common + xcode + android + dev + pycache
EOF
}

case "$MODE" in
  scan)
    scan
    ;;
  analyze)
    analyze_large_folders
    ;;
  clean)
    case "$TARGET" in
      common) clean_common ;;
      xcode) clean_xcode ;;
      android) clean_android ;;
      dev) clean_dev ;;
      pycache) clean_pycache ;;
      archives) clean_archives ;;
      all)
        clean_common
        clean_xcode
        clean_android
        clean_dev
        clean_pycache
        ;;
      *)
        help
        exit 1
        ;;
    esac
    ;;
  *)
    help
    ;;
esac