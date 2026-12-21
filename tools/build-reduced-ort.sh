#!/usr/bin/env bash
# Builds the binary this package ships: ONNX Runtime 1.24.2 for iOS and macOS with only the operators in
# required_operators.config, the CPU execution provider only, packaged by make_xcframework.sh.
#
# Needs Xcode 16.2, the Xcode Microsoft built its 1.24.2 release with. Another Xcode compiles the arm64 kernels
# differently, and the outputs stop matching Microsoft's release bit for bit. Xcode 16.2 can sit next to a newer Xcode
# as /Applications/Xcode_16.2.app; it doesn't have to open, the command-line tools are enough.
# Run it from a Python venv with cmake in it (python3 -m venv v && v/bin/pip install cmake && . v/bin/activate); the
# release was built with Python 3.12 and cmake 3.31. The onnxruntime checkout must be the v1.24.2 tag, unmodified; the
# build writes only to <work dir>. ORT embeds its source and build paths in the binary, so keep both outside your home
# directory: release 1.24.2-helix.3 was built from /tmp/hel-2428-ort15/onnxruntime into /tmp/hel-2428-ort15/work.
#
# Usage: build-reduced-ort.sh <onnxruntime checkout> <work dir>
# Output: <work dir>/out/onnxruntime.xcframework and onnxruntime-libs.zip, with the checksum for Package.swift. Attach the
# zip to the release as onnxruntime-libs-<version>.zip, the name Package.swift downloads.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ORT=$(cd "${1:?usage: $0 <onnxruntime checkout> <work dir>}" && pwd); WORK=${2:?usage: $0 <onnxruntime checkout> <work dir>}
ORT_COMMIT=058787ceead760166e3c50a0a4cba8a833a6f53f   # microsoft/onnxruntime tag v1.24.2
XCODE=16.2

export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode_$XCODE.app/Contents/Developer}
[[ $(xcodebuild -version | head -1) == "Xcode $XCODE" ]] || { echo "needs Xcode $XCODE, set DEVELOPER_DIR (now $DEVELOPER_DIR)" >&2; exit 1; }
[[ $(git -C "$ORT" rev-parse HEAD) == "$ORT_COMMIT" ]] || { echo "$ORT is not onnxruntime v1.24.2 ($ORT_COMMIT)" >&2; exit 1; }
[[ -z $(git -C "$ORT" status --porcelain) ]] || { echo "$ORT has local changes" >&2; exit 1; }
VENV=$(python3 -c 'import sys; print(sys.prefix if sys.prefix != sys.base_prefix else "")')
[[ -n $VENV && $(command -v cmake) == "$VENV/bin/cmake" ]] || { echo "run from a Python venv with cmake in it (see the header)" >&2; exit 1; }
# Keep only the venv and the system directories: cmake finds packages through PATH, and a flatbuffers elsewhere on it
# (Homebrew's, or the Android SDK emulator's) replaces ORT's own and breaks the macOS slice.
export PATH="$VENV/bin:/usr/bin:/bin:/usr/sbin:/sbin"

[[ $WORK == /* ]] || WORK=$PWD/$WORK
[[ $ORT != "$HOME"/* && $WORK != "$HOME"/* ]] || { echo "keep the checkout and <work dir> outside $HOME (see the header)" >&2; exit 1; }
mkdir -p "$WORK"; WORK=$(cd "$WORK" && pwd)
python3 "$ORT/tools/ci_build/github/apple/build_apple_framework.py" --config Release --build_dir "$WORK/build" \
  --include_ops_by_config "$HERE/required_operators.config" "$HERE/apple_framework_build_settings.json"
[[ -z $(git -C "$ORT" status --porcelain) ]] || { echo "the build changed $ORT" >&2; exit 1; }
"$HERE/make_xcframework.sh" "$WORK/build" Release "$WORK/out"
