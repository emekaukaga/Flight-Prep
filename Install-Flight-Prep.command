#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
echo "Flight Prep 1.1 — macOS installation"
if [[ "$(uname -s)" != Darwin ]]; then
  echo "This installer must run on macOS."
  exit 1
fi
major="$(sw_vers -productVersion | cut -d. -f1)"
if (( major < 13 )); then
  echo "Flight Prep requires macOS Ventura (13) or newer."
  exit 1
fi
if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Installing Apple's free Command Line Tools is a one-time requirement."
  xcode-select --install || true
  echo "After installation completes, run Install-Flight-Prep.command again."
  exit 1
fi
build="$(mktemp -d "${TMPDIR:-/tmp}/flightprep.XXXXXX")"
trap 'rm -rf -- "$build"' EXIT
app="$build/Flight Prep.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Source/Info.plist "$app/Contents/Info.plist"
cp Source/Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
architecture="$(uname -m)"
echo "Running calendar calculation tests..."
xcrun swiftc -target "${architecture}-apple-macos13.0" Source/FlightCalendar.swift Tests/TestMain.swift -o "$build/calendar-tests"
"$build/calendar-tests"
echo "Building native Flight Prep app..."
xcrun swiftc -O -target "${architecture}-apple-macos13.0" Source/FlightCalendar.swift Source/FlightPrepApp.swift -o "$app/Contents/MacOS/FlightPrep"
chmod +x "$app/Contents/MacOS/FlightPrep"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
# Install system-wide only if the directory is already user-writable. No administrator password.
destination="/Applications/Flight Prep.app"
if [[ ! -w /Applications ]]; then
  mkdir -p "$HOME/Applications"
  destination="$HOME/Applications/Flight Prep.app"
fi
if [[ -e "$destination" ]]; then
  echo "An existing app is installed at $destination."
  read -r -p "Move it aside and install this version? [y/N] " reply
  if [[ "$reply" != y && "$reply" != Y ]]; then
    echo "Cancelled; the existing app was not changed."
    exit 0
  fi
  backup="${destination%.app} Backup $(date +%Y%m%d-%H%M%S).app"
  mv -- "$destination" "$backup"
fi
ditto "$app" "$destination"
echo "Installed: $destination"
open "$destination"
echo "Done. Flight Prep will be available from Spotlight or Applications."
