# Apple / Swift notes (Vidora)

For agents and merge guidance, see **[`AGENTS.md`](AGENTS.md)**.

This fork adds:

1. **C API helpers** in `bindings/c` for Swift (no C++ in the app):
   - `session_create_defaults`, `session_add_magnet`, `session_add_magnet_with_resume`
   - `session_configure_download_performance`
   - `torrent_pause` / `torrent_resume` / `torrent_save_resume_data`
   - `torrent_has_metadata`, `torrent_file_count`, `torrent_file_at`
   - `torrent_set_file_priority` / `torrent_set_file_priorities`
   - `session_post_torrent_updates`, `torrent_get_name`, `torrent_is_paused`
   - `alert_resume_data` (extract bytes from `save_resume_data_alert`)

2. **CMake `c-bindings` option** — builds `torrent-rasterbar-c` static library.

3. **`scripts/build-apple-xcframework.sh`** — produces `dist/LibtorrentC.xcframework`
   (macOS arm64, iOS device, iOS Simulator) with C headers + module map.

## Build XCFramework

```bash
git submodule update --init deps/try_signal
export BOOST_ROOT=/path/to/boost   # directory containing boost/
export CMAKE=$(command -v cmake)   # or path to cmake
./scripts/build-apple-xcframework.sh
```

Copy `dist/LibtorrentC.xcframework` into Vidora’s `video-down-rl/LibtorrentKit/`.
