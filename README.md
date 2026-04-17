# AppReclaim

AppReclaim is a native macOS utility for:

- reviewing installed apps
- finding likely leftover files for true uninstall flows
- surfacing reclaimable storage categories like caches, installers, logs, and developer data
- moving selected items to Trash with an audit history

## Run locally

```bash
./script/build_and_run.sh
```

## Verify build only

```bash
./script/build_and_run.sh --verify
```

## Project shape

- `Sources/AppReclaim/App`: app entrypoint
- `Sources/AppReclaim/Models`: domain models
- `Sources/AppReclaim/Services`: scanning and trash actions
- `Sources/AppReclaim/Stores`: app state and persistent history
- `Sources/AppReclaim/Views`: SwiftUI desktop UI
- `script/build_and_run.sh`: local build/run entrypoint
