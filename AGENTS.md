# AGENTS.md — neneds/libtorrent (Vidora / Apple fork)

Guidance for AI agents and humans working in this repository.

## Purpose of this fork

This is a fork of [arvidn/libtorrent](https://github.com/arvidn/libtorrent) based on branch **`RC_2_1`**.

Remote: `git@github.com:neneds/libtorrent.git`

It exists to support **Vidora** (iOS 18+ / macOS 15+ Swift app) with:

1. A **C API** surface Swift can call (Swift cannot call C++ or C varargs cleanly).
2. **CMake `c-bindings`** to build a static `torrent-rasterbar-c` library.
3. An **Apple XCFramework** build script for macOS + iOS device + iOS Simulator.

Consumer package in Vidora: `video-down-rl/LibtorrentKit` (Swift wrapper + `binaryTarget` of `LibtorrentC.xcframework`).

Related human-oriented notes: [`APPLE_SWIFT.md`](APPLE_SWIFT.md).

---

## Fork-only changes (preserve across upstream merges)

When merging from upstream `arvidn/libtorrent` (`RC_2_1` or `master` / `RC_*`), **re-apply or carefully resolve** these files. They are intentional fork deltas, not accidental local edits.

| Path | What changed | Why |
|------|----------------|-----|
| [`bindings/c/include/libtorrent.h`](bindings/c/include/libtorrent.h) | Added block marked `// --- Vidora / Swift helpers ---` | Non-variadic + file-priority APIs for Swift |
| [`bindings/c/src/library.cpp`](bindings/c/src/library.cpp) | Implementations of those helpers; extra includes (`torrent_info`, `torrent_flags`, `download_priority`) | Same |
| [`bindings/CMakeLists.txt`](bindings/CMakeLists.txt) | `option(c-bindings …)` + `torrent-rasterbar-c` static target + install of C headers | Build C binding with CMake (Jamfile alone is not enough for Apple packaging) |
| [`CMakeLists.txt`](CMakeLists.txt) | One comment that C bindings are gated in `bindings/CMakeLists.txt` | Discoverability only |
| [`scripts/build-apple-xcframework.sh`](scripts/build-apple-xcframework.sh) | **New file** | Produces `dist/LibtorrentC.xcframework` |
| [`APPLE_SWIFT.md`](APPLE_SWIFT.md) | **New file** | Human build notes |
| [`AGENTS.md`](AGENTS.md) | **New file** (this file) | Agent/merge guidance |

### Do not commit / ignore when merging

- `build-apple/`, `dist/`, `*.xcframework` outputs  
- Vendored Boost / CMake app copies  
- `deps/*` submodule checkouts (use `git submodule update --init`)

Required submodule for builds: `deps/try_signal`.

---

## Vidora / Swift C API additions

Upstream C binding already had session create/add (variadic tag lists), status, alerts, remove, etc.

**Problem:** Swift cannot call `session_create(int first_tag, ...)` / `session_add_torrent(...)` varargs.

**Solution:** fixed-arity helpers (all return `0` / non-null on success unless noted):

| Function | Role |
|----------|------|
| `session_create_defaults()` | Session with status/error/storage alerts + DHT/LSD/UPnP/NAT-PMP |
| `session_add_magnet(ses, uri, save_path, flags)` | Add magnet; `flags` = `torrent_flags` bitfield (e.g. `TF_AUTO_MANAGED \| TF_DUPLICATE_IS_ERROR`) |
| `session_post_torrent_updates(ses)` | Drive `state_update_alert` polling |
| `torrent_pause` / `torrent_resume` | Pause clears auto-managed; resume restores it |
| `torrent_has_metadata` | Ready for file listing |
| `torrent_file_count` / `torrent_file_at` | Enumerate files (path + size) |
| `torrent_set_file_priority` / `torrent_set_file_priorities` | Selective download (Vidora: video + subtitle only; `0` = don't download, `4` = default) |
| `torrent_get_name` / `torrent_is_paused` | UI metadata |

Keep new declarations **grouped** under the `Vidora / Swift helpers` comment so merges stay easy to spot.

Prefer **additive** C API changes. Avoid renaming or reshaping existing upstream C symbols (`session_create`, `torrent_get_status`, alert helpers, etc.).

---

## Apple XCFramework build

```bash
git submodule update --init deps/try_signal
export BOOST_ROOT=/path/to/boost   # directory that contains boost/ headers
export CMAKE=$(command -v cmake)
./scripts/build-apple-xcframework.sh
```

Script expectations:

- `-Dc-bindings=ON -Dwebtorrent=OFF -DBUILD_SHARED_LIBS=OFF`
- Slices: **macos-arm64**, **ios-arm64**, **ios-arm64-simulator**
- Combines `libtorrent-rasterbar.a` + `libtorrent-rasterbar-c.a` → `libLibtorrentC.a`
- Headers = `bindings/c/include/*.h` + `module.modulemap` (`module LibtorrentC`)
- Output: `dist/LibtorrentC.xcframework`

Copy into Vidora:

```bash
cp -R dist/LibtorrentC.xcframework /path/to/videodown-rl/video-down-rl/LibtorrentKit/
```

Default Apple deployment in the script: iOS **18.0**, macOS **15.0** (align with Vidora).

---

## Merging with upstream (checklist for agents)

1. **Identify upstream target**  
   Prefer merging **`RC_2_1`** (current fork base). Merging `master` / other RC lines may need larger conflict resolution.

2. **Fetch & merge (or rebase) only after listing conflicts in fork files**  
   ```bash
   git fetch https://github.com/arvidn/libtorrent.git RC_2_1
   git merge FETCH_HEAD   # or rebase, per maintainer preference
   ```

3. **If `bindings/c/include/libtorrent.h` or `library.cpp` conflict**  
   - Keep upstream changes to existing APIs.  
   - **Re-append** the entire `Vidora / Swift helpers` section and their `library.cpp` implementations if the conflict wiped them.  
   - Re-check includes in `library.cpp`: `torrent_info.hpp`, `torrent_flags.hpp`, `download_priority.hpp`.

4. **If `bindings/CMakeLists.txt` conflict**  
   - Keep upstream `python-bindings` subdirectory logic.  
   - Restore the full `option(c-bindings)` / `torrent-rasterbar-c` block.

5. **After merge, verify**  
   ```bash
   # macOS smoke: C binding target
   cmake -S . -B build-check -Dc-bindings=ON -Dwebtorrent=OFF -DBUILD_SHARED_LIBS=OFF \
     -DBoost_INCLUDE_DIR="$BOOST_ROOT" -DBOOST_ROOT="$BOOST_ROOT"
   cmake --build build-check --target torrent-rasterbar-c
   # Optional full Apple package
   ./scripts/build-apple-xcframework.sh
   ```

6. **Do not “simplify” by removing C helpers in favor of C++** — Vidora’s SPM package depends on the C module (`LibtorrentC`).

7. **Alert type constants** used by Vidora (from `libtorrent_alerts.h`) that must keep working:  
   `ALERT_METADATA_RECEIVED` (45), `ALERT_TORRENT_FINISHED` (26), `ALERT_TORRENT_ERROR` (64), `ALERT_STATE_UPDATE` (68).  
   If upstream regenerates alert IDs, update Vidora’s `P2PDownloadService` accordingly.

---

## Out of scope for this repo

- Swift / ObjC++ / SPM package code → lives in **Vidora** (`LibtorrentKit`, `P2PDownloadService`).  
- App UI, Live Activity, magnet persistence → Vidora only.  
- Do not vendor Boost or Xcode SDKs into this git tree.

---

## Quick orientation

| Need | Location |
|------|----------|
| Upstream BitTorrent engine | `src/`, `include/libtorrent/` |
| Existing C binding (Jam) | `bindings/c/Jamfile` |
| Fork CMake C binding | `bindings/CMakeLists.txt` (`-Dc-bindings=ON`) |
| Swift-facing API | end of `bindings/c/include/libtorrent.h` |
| Apple packaging | `scripts/build-apple-xcframework.sh` |
