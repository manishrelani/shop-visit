# Shop Visits

A Flutter app for field agents who work with unreliable coverage. Log a shop name, outcome and optional note. Each visit is saved on the phone before the app tries to sync it.

[Demo video](https://drive.google.com/file/d/1XP9r4Yj4BaOtWh56Rk5H7EKYjcMTdTRL/view?usp=drive_link)

## Clone the repository

```sh
git clone https://github.com/manishrelani/shop-visit.git
cd shop-visit
```

## Run the app

Use Flutter with Dart 3.14 or a compatible later 3.x release. The project builds with Flutter 3.50.1 and Dart 3.14.0.

Start an Android emulator with the Android SDK, open iOS Simulator with Xcode on macOS, or connect a phone. With one mobile device available, run this command from the project root.

```sh
flutter run
```

Flutter fetches the dependencies. The generated Drift database code is included. No API key or separate server is required.

## Try it offline

1. Turn off Wi-Fi and mobile data on the test device.
2. Tap **Log visit**, enter a shop name and outcome, and tap **Save visit**.
3. Close the app completely. Reopen it offline and confirm the visit appears once in **Today’s visits** with a warning icon.
4. Reconnect and leave the app open. The same card should eventually show a checkmark. The simulated server sometimes rejects an upload so you can see the app retry.

Only notes longer than the first line have an arrow. Tap the card to expand or collapse the note.

## Sync status

| Indicator | Meaning |
| --- | --- |
| Warning icon | Saved locally, awaiting confirmation |
| Moving border | Upload in progress |
| Checkmark | Accepted by the simulated server |

Drift stores visits in SQLite. The list shows one day at a time, newest first. Sync checks pending visits across all dates after a save, on launch and when the app returns to the foreground.

While offline, the app waits for a connection. If an upload fails or only some visits are accepted, it retries the unconfirmed IDs after 10, 20 and 40 seconds, then every 60 seconds until confirmed.

**The phone holds the only copy.** The fake server simulates responses without making HTTP requests. Clearing app data or uninstalling the app can erase visits, including those marked as synced.

## Run the checks

```sh
flutter analyze
flutter test
```

The two tests use SQLite, simulated connectivity and a fake clock. They check that an offline visit uploads once on reconnection and that failed uploads retry the same IDs at increasing intervals until accepted.

## What I’d change next

Replace the fake server with one that stores visits by their existing IDs. If an upload succeeds but its response gets lost, retrying the same ID would leave a single visit on the server.
