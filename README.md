# Rolly Roll 📸

An iOS app that reads your photo gallery **in place** and automatically groups
your pictures by **Country → Date → Venue (café/place)** — no uploading, no
changes to your originals.

## What it does

- Reads your photo library with your permission (read-only).
- For each photo, pulls the **date** and **GPS coordinates** already stored in it.
- Turns coordinates into a **country** and a **place/venue name** using Apple's
  built-in geocoder — **free, no API key required**.
- Shows a browsable tree:

```
🇯🇵 Japan
  └─ March 2026
       ├─ Blue Bottle Coffee (4)
       └─ Streamer Coffee (7)
🇫🇷 France
  └─ January 2026
       └─ Café de Flore (12)
```

Your real Photos app is never touched. Rolly Roll is a smart *viewer*.

## Requirements

- A **Mac** with **Xcode 15 or later** (iOS apps can only be built on a Mac).
- An iPhone running **iOS 17+**, or the iOS Simulator.

> Note: the Simulator usually has no photos with GPS data, so country/venue
> grouping is best tested on a real iPhone. You can add sample photos with
> location to the Simulator via its own Photos app.

## How to open and run

1. Open `RollyRoll.xcodeproj` in Xcode.
2. Select the **RollyRoll** scheme and a device (your iPhone or a simulator).
3. If running on a real device: in the target's **Signing & Capabilities**
   tab, pick your Apple ID team (automatic signing is already on).
4. Press **Run** (⌘R).
5. When prompted, allow photo access. Grouping begins automatically.

## Project layout

```
RollyRoll/
├─ RollyRollApp.swift        App entry point
├─ Models/
│  ├─ PhotoItem.swift        One photo + its resolved place
│  └─ PhotoGroup.swift       Country / Date / Venue group types
├─ Services/
│  ├─ PhotoLibraryModel.swift  Permissions, loading, orchestration
│  ├─ GeocodingService.swift   Coordinates → country/venue (cached, throttled)
│  ├─ PhotoGrouper.swift        Builds the Country→Month→Venue tree
│  └─ ThumbnailLoader.swift     Loads thumbnails from PhotoKit
└─ Views/
   ├─ RootView.swift          Permission / loading / ready states
   ├─ CountryListView.swift   Country list + drill-in detail
   └─ ThumbnailView.swift     A single photo thumbnail
```

## Known limitations (first version)

- **Photos without GPS** (location was off, screenshots, saved images) land in
  an **"Unknown location"** group — there's no way to place them on a map.
- **Venue accuracy** depends on GPS precision and how well Apple knows the spot.
  Dense city cafés resolve well; some places return only a street/area.
- **Geocoding is rate-limited** by Apple, so large libraries resolve gradually.
  Results are cached to disk, so later launches are fast.

## Possible next steps

- Google Places integration for sharper café names (needs an API key).
- A map view of where photos were taken.
- Search and filtering by country or venue.
