#!/usr/bin/env bash
# Packages build_apple_framework.py's build as the library-format xcframework Helix's ORT package ships: static libraries
# plus Headers/onnxruntime (framework bundles get embedded and fail App Store validation, ITMS-90208). Each library is
# re-prelinked by prelink_strippable.sh, so an app's linker can drop what a reduced build no longer registers.
# Usage: make_xcframework.sh <build dir> <config: Release|MinSizeRel> <out dir>
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
BUILD=$(cd "${1:?usage: $0 <build dir> <config> <out dir>}" && pwd); CONFIG=${2:?}; OUT=${3:?}
I=$BUILD/intermediates
rm -rf "$OUT" && mkdir -p "$OUT/stage"
args=()
for pair in iphoneos:ios iphonesimulator:sim macosx:macos; do
  sysroot=${pair%%:*}; name=${pair##*:}; fw=$I/frameworks/$sysroot/onnxruntime.framework
  [[ $sysroot == macosx ]] && fw=$fw/Versions/A
  mkdir -p "$OUT/stage/$name/Headers/onnxruntime"
  cp "$fw"/Headers/*.h "$OUT/stage/$name/Headers/onnxruntime/"
  thin=()
  for dir in "$I/${sysroot}"_*; do
    arch=${dir##*_}; [[ $dir == *x86_64 ]] && arch=x86_64
    "$HERE/prelink_strippable.sh" "$dir/$CONFIG/static_libraries" "$OUT/stage/$name/$arch.a"
    thin+=("$OUT/stage/$name/$arch.a")
  done
  lipo -create "${thin[@]}" -output "$OUT/stage/$name/libonnxruntime-$name.a" && rm "${thin[@]}"
  args+=(-library "$OUT/stage/$name/libonnxruntime-$name.a" -headers "$OUT/stage/$name/Headers")
done
xcodebuild -create-xcframework "${args[@]}" -output "$OUT/onnxruntime.xcframework"
rm -rf "$OUT/stage"
# Self-check: the three slices the package has always had, and no Core ML header (the bindings key off it, cxx_api.h)
ids=$(plutil -extract AvailableLibraries json -o - "$OUT/onnxruntime.xcframework/Info.plist" | python3 -c 'import json,sys; print(" ".join(sorted(l["LibraryIdentifier"] for l in json.load(sys.stdin))))')
[[ $ids == "ios-arm64 ios-arm64_x86_64-simulator macos-arm64_x86_64" ]] || { echo "unexpected slices: $ids" >&2; exit 1; }
! find "$OUT" -name coreml_provider_factory.h | grep -q . || { echo "Core ML header present" >&2; exit 1; }
cp "$BUILD/framework_out/LICENSE" "$OUT/"   # ORT's MIT licence, which has to travel with the binary
(cd "$OUT" && zip -q -X -r -y onnxruntime-libs.zip onnxruntime.xcframework LICENSE && swift package compute-checksum onnxruntime-libs.zip && ls -l onnxruntime-libs.zip)
find "$OUT/onnxruntime.xcframework" -name '*.a' -exec lipo -info {} \;
