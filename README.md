# Metr

Metr is an iOS app for worship musicians. Instead of a click track or in-ear monitors, it listens to the live band and continuously estimates the current tempo, giving simple visual feedback on whether the band is speeding up, slowing down, or holding steady.

## Features

- Live BPM readout with a trend indicator (Home)
- Setlist management — drag to reorder, swipe to delete
- Song search with tempo lookup, powered by [GetSongBPM](https://getsongbpm.com)
- A landscape "stage view" for glanceable use while performing

## Setup

1. Open `metr.xcodeproj` in Xcode.
2. Get a free API key from [getsongbpm.com/api](https://getsongbpm.com/api).
3. Copy `Secrets.example.swift` to `metr/Config/Secrets.swift` and add your key.
4. Build and run.

## Attribution

Song tempo data is provided by [GetSongBPM.com](https://getsongbpm.com).
