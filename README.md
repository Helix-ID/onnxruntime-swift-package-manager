# ONNX Runtime 1.24.2 for Swift Package Manager (Helix)

The ONNX Runtime package that Helix's iOS SDK, HelixVoice, depends on. You don't add it yourself: Xcode fetches it when you add HelixVoice.

- **Objective-C bindings** (`objectivec/`): Microsoft's, from `microsoft/onnxruntime-swift-package-manager` tag 1.24.2, unchanged.
- **Binary**: ONNX Runtime 1.24.2 built from Microsoft's v1.24.2 source with only the operators of the models in HelixVoice's manifest and only the CPU execution provider, as a library-format xcframework so apps pass App Store validation (ITMS-90208). It's the one file on this repository's release of the same tag. Release 1.24.2 still holds Microsoft's full binary for HelixVoice 2.0.5 and earlier.

## Rebuilding the binary

`tools/build-reduced-ort.sh <onnxruntime checkout at v1.24.2> <work dir>` builds the xcframework and its zip and prints the checksum for `Package.swift`. It needs Xcode 16.2, the Xcode Microsoft built 1.24.2 with, so that outputs on Helix's models match Microsoft's release bit for bit, and Python 3 with `cmake`. The full build of five slices takes about 25 minutes on an M4 Pro.

- `tools/required_operators.config`: the operators kept, the same list as Helix's Android SDK plus the NCHWc kernels that the x86_64 slices use. It names each operator at opsets 17, 18 and 21, the opsets of the manifest's models. A model with any other operator fails to load, so add it here and rebuild before such a model ships.
- `tools/apple_framework_build_settings.json`: Microsoft's `default_full_apple_framework_build_settings.json` without Core ML and XNNPACK.
- `tools/make_xcframework.sh` and `tools/prelink_strippable.sh`: the packaging. ORT's own packaging merges each static library into one object that an app's linker can't dead-strip, so the kernels the operator list drops would stay in the app. `prelink_strippable.sh` merges it so they can be stripped.

Licensed under the MIT License, see [LICENSE](LICENSE). ONNX Runtime is a Microsoft project.
