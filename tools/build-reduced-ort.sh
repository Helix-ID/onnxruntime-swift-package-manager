#!/usr/bin/env bash
# Builds the binary this package ships: ONNX Runtime 1.24.2 for iOS and macOS with only the operators in
# required_operators.config, the CPU execution provider only, packaged by make_xcframework.sh.
#
# Needs Xcode 16.2, the Xcode Microsoft built its 1.24.2 release with. Another Xcode compiles the arm64 kernels
# differently, and the outputs stop matching Microsoft's release bit for bit. Xcode 16.2 can sit next to a newer Xcode
# as /Applications/Xcode_16.2.app; it doesn't have to open, the command-line tools are enough.
# Needs Python 3 with cmake on PATH (pip install cmake). The onnxruntime checkout must be the v1.24.2 tag, unmodified;
# the build writes only to <work dir>.
#
# Usage: build-reduced-ort.sh <onnxruntime checkout> <work dir>
# Output: <work dir>/out/onnxruntime.xcframework and onnxruntime-libs.zip, with the checksum for Package.swift.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ORT=$(cd "${1:?usage: $0 <onnxruntime checkout> <work dir>}" && pwd); WORK=${2:?usage: $0 <onnxruntime checkout> <work dir>}
ORT_COMMIT=058787ceead760166e3c50a0a4cba8a833a6f53f   # microsoft/onnxruntime tag v1.24.2
XCODE=16.2

export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode_$XCODE.app/Contents/Developer}
[[ $(xcodebuild -version | head -1) == "Xcode $XCODE" ]] || { echo "needs Xcode $XCODE, set DEVELOPER_DIR (now $DEVELOPER_DIR)" >&2; exit 1; }
[[ $(git -C "$ORT" rev-parse HEAD) == "$ORT_COMMIT" ]] || { echo "$ORT is not onnxruntime v1.24.2 ($ORT_COMMIT)" >&2; exit 1; }
[[ -z $(git -C "$ORT" status --porcelain) ]] || { echo "$ORT has local changes" >&2; exit 1; }
command -v cmake >/dev/null || { echo "cmake is not on PATH (pip install cmake)" >&2; exit 1; }

mkdir -p "$WORK"; WORK=$(cd "$WORK" && pwd)
python3 "$ORT/tools/ci_build/github/apple/build_apple_framework.py" --config Release --build_dir "$WORK/build" \
  --include_ops_by_config "$HERE/required_operators.config" "$HERE/apple_framework_build_settings.json"
[[ -z $(git -C "$ORT" status --porcelain) ]] || { echo "the build changed $ORT" >&2; exit 1; }
"$HERE/make_xcframework.sh" "$WORK/build" Release "$WORK/out"
