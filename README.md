# Flight Prep 1.1 for Mac

A native, offline SwiftUI macOS application. No browser, server, subscription, or recurring iOS provisioning. It runs on macOS Ventura 13 or later, on Apple Silicon and Intel when built on that Mac.

## Installation (one time)
1. Unzip this archive.
2. Open the extracted FlightPrep-Mac folder and double-click Install-Flight-Prep.command.
3. If macOS does not allow the downloaded script to launch, inspect its contents and run it in Terminal using `bash ` followed by the path to the script (drag the script into Terminal to insert the path).
4. If prompted to install Apple's Command Line Tools, install them once, then run Install-Flight-Prep.command again. Full Xcode and an Apple Developer account are not required.
5. The script builds a native app for your Mac, runs calendar tests, applies a local ad-hoc signature, and installs Flight Prep.app in /Applications if writable, otherwise ~/Applications. It also opens it. An existing installation is only moved aside with your explicit confirmation.

After installation, open Flight Prep in Spotlight or Applications. There is no 7-day signing expiration. Re-running the installer is only necessary for updates or if the app is removed.

## Usage
Select the airport's time zone *before* choosing the local flight date and time, then enter your duration preferences. Time zone changes preserve the underlying instant, so adjust the departure time afterward. The default schedule for a 7 PM flight is:
- Uber to Airport: 5:15–5:45 PM
- Check-In/Security: 5:45–6:15 PM
- Boarding: 6:15–6:45 PM
- Taxi buffer: 6:45–7:00 PM (not exported unless enabled)

The default timing values are 15, 30, 30, and 30 minutes respectively. The Mac remembers your durations and toggle preferences. Set optional durations to zero to omit them; boarding must be at least one minute. The preview displays dates to make midnight crossings clear.

Choose Generate Calendar (.ics) to save an iCalendar file in the location of your choice. Enable Open Calendar after saving if you want Apple Calendar to open the saved file. Confirm the import in Calendar to add the events. No calendar account is contacted by Flight Prep and no events are inserted without the import. The exported file uses UTC timestamps for accurate time-zone conversion.

## Contents
- Install-Flight-Prep.command: one-time local build, test and installation script
- Source: native SwiftUI application, calendar calculation engine, and app metadata
- Tests: calendar calculation and ICS-format assertions

## Build status
The source and installer were created on Linux, where the macOS SDK and Swift compiler are unavailable. The included native tests run on the Mac before app installation. The archive and shell syntax were verified, but the native GUI and compilation have not been verified here. This is a source-based installer, not a precompiled or notarized DMG. Includes a custom macOS app icon adapted from the supplied reference.
