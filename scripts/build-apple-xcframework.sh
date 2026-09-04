#!/usr/bin/env bash
# Build a LibtorrentC.xcframework (libtorrent + C bindings) for macOS / iOS / iOS Simulator.
# Usage:
#   ./scripts/build-apple-xcframework.sh
# Optional env:
#   BOOST_ROOT, CMAKE, OUTPUT_DIR, BUILD_ROOT, DEPLOYMENT_TARGET

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CMAKE="${CMAKE:-$(command -v cmake || true)}"
if [[ -z "${CMAKE}" && -x "/Users/denisemerlidecastro/Downloads/Code/videodown-rl/vendor/cmake-app/Contents/bin/cmake" ]]; then
  CMAKE="/Users/denisemerlidecastro/Downloads/Code/videodown-rl/vendor/cmake-app/Contents/bin/cmake"
fi
if [[ -z "${CMAKE}" ]]; then
  echo "cmake not found" >&2
  exit 1
fi

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
BOOST_ROOT="${BOOST_ROOT:-${ROOT}/../videodown-rl/vendor/boost_1_86_0}"
if [[ ! -d "${BOOST_ROOT}/boost" ]]; then
  BOOST_ROOT="${BOOST_ROOT:-/opt/homebrew/opt/boost/include}"
fi
# Homebrew boost puts headers in include/
if [[ -d /opt/homebrew/opt/boost/include/boost && ! -d "${BOOST_ROOT}/boost" ]]; then
  BOOST_ROOT="/opt/homebrew/opt/boost/include"
fi
if [[ ! -d "${BOOST_ROOT}/boost" ]]; then
  # Last resort: vendored copy next to this repo layout used during Vidora spike
  CANDIDATE="/Users/denisemerlidecastro/Downloads/Code/videodown-rl/vendor/boost_1_86_0"
  if [[ -d "${CANDIDATE}/boost" ]]; then
    BOOST_ROOT="${CANDIDATE}"
  else
    echo "Boost headers not found. Set BOOST_ROOT to a directory containing boost/." >&2
    exit 1
  fi
fi

BUILD_ROOT="${BUILD_ROOT:-${ROOT}/build-apple}"
OUTPUT_DIR="${OUTPUT_DIR:-${ROOT}/dist}"
DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET:-18.0}"
JOBS="$(sysctl -n hw.ncpu 2>/dev/null || echo 4)"

mkdir -p "${BUILD_ROOT}" "${OUTPUT_DIR}"

COMMON_FLAGS=(
  -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_CXX_STANDARD=17
  -DBUILD_SHARED_LIBS=OFF
  -Dbuild_tests=OFF
  -Dbuild_examples=OFF
  -Dbuild_tools=OFF
  -Dpython-bindings=OFF
  -Dwebtorrent=OFF
  -Dencryption=ON
  -Dc-bindings=ON
  -DBoost_INCLUDE_DIR="${BOOST_ROOT}"
  -DBOOST_ROOT="${BOOST_ROOT}"
  -Wno-dev
)

configure_and_build() {
  local name="$1"
  shift
  local build_dir="${BUILD_ROOT}/${name}"
  mkdir -p "${build_dir}"
  echo "==> Configuring ${name}"
  "${CMAKE}" -S "${ROOT}" -B "${build_dir}" "${COMMON_FLAGS[@]}" "$@" \
    -DCMAKE_INSTALL_PREFIX="${build_dir}/install"
  echo "==> Building ${name}"
  "${CMAKE}" --build "${build_dir}" --config Release -j "${JOBS}"
  echo "==> Installing ${name}"
  "${CMAKE}" --install "${build_dir}"
}

CLANG="$(xcrun -f clang)"
CLANGXX="$(xcrun -f clang++)"
MAC_SDK="$(xcrun --sdk macosx --show-sdk-path)"
IOS_SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
SIM_SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"

configure_and_build macos \
  -DCMAKE_OSX_SYSROOT="${MAC_SDK}" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
  -DCMAKE_C_COMPILER="${CLANG}" \
  -DCMAKE_CXX_COMPILER="${CLANGXX}"

configure_and_build ios \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_SYSROOT="${IOS_SDK}" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET}" \
  -DCMAKE_C_COMPILER="${CLANG}" \
  -DCMAKE_CXX_COMPILER="${CLANGXX}"

configure_and_build iossim \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_SYSROOT="${SIM_SDK}" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET}" \
  -DCMAKE_C_COMPILER="${CLANG}" \
  -DCMAKE_CXX_COMPILER="${CLANGXX}"

combine_libs() {
  local install_dir="$1"
  local out_lib="$2"
  local rasterbar="${install_dir}/lib/libtorrent-rasterbar.a"
  local cbind="${install_dir}/lib/libtorrent-rasterbar-c.a"
  if [[ ! -f "${rasterbar}" || ! -f "${cbind}" ]]; then
    echo "Missing libraries in ${install_dir}/lib" >&2
    ls -la "${install_dir}/lib" >&2 || true
    exit 1
  fi
  libtool -static -o "${out_lib}" "${rasterbar}" "${cbind}"
}

HEADERS_STAGE="${BUILD_ROOT}/c-headers"
mkdir -p "${HEADERS_STAGE}"
rsync -a "${ROOT}/bindings/c/include/" "${HEADERS_STAGE}/"
# module map for Swift / Clang
cat > "${HEADERS_STAGE}/module.modulemap" <<'EOF'
module LibtorrentC {
    umbrella header "libtorrent.h"
    header "libtorrent_settings.h"
    header "libtorrent_alerts.h"
    export *
    link "LibtorrentC"
}
EOF

MAC_COMBINED="${BUILD_ROOT}/macos/libLibtorrentC.a"
IOS_COMBINED="${BUILD_ROOT}/ios/libLibtorrentC.a"
SIM_COMBINED="${BUILD_ROOT}/iossim/libLibtorrentC.a"
combine_libs "${BUILD_ROOT}/macos/install" "${MAC_COMBINED}"
combine_libs "${BUILD_ROOT}/ios/install" "${IOS_COMBINED}"
combine_libs "${BUILD_ROOT}/iossim/install" "${SIM_COMBINED}"

XCFRAMEWORK="${OUTPUT_DIR}/LibtorrentC.xcframework"
if [[ -d "${XCFRAMEWORK}" ]]; then
  mv "${XCFRAMEWORK}" "${OUTPUT_DIR}/LibtorrentC.xcframework.bak.$(date +%s)"
fi

echo "==> Creating XCFramework"
"${DEVELOPER_DIR}/usr/bin/xcodebuild" -create-xcframework \
  -library "${MAC_COMBINED}" -headers "${HEADERS_STAGE}" \
  -library "${IOS_COMBINED}" -headers "${HEADERS_STAGE}" \
  -library "${SIM_COMBINED}" -headers "${HEADERS_STAGE}" \
  -output "${XCFRAMEWORK}"

echo "Done: ${XCFRAMEWORK}"
