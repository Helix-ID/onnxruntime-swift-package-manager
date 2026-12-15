# ONNX Runtime 1.24.2 for Swift Package Manager (Helix)

The ONNX Runtime package that Helix's iOS SDK, HelixVoice, depends on. You don't add it yourself: Xcode fetches it when you add HelixVoice.

- **Objective-C bindings** (`objectivec/`): Microsoft's, from `microsoft/onnxruntime-swift-package-manager` tag 1.24.2, unchanged.
- **Binary**: ONNX Runtime 1.24.2 built from Microsoft's v1.24.2 source with only the operators of the models in HelixVoice's manifest and only the CPU execution provider, as a library-format xcframework so apps pass App Store validation (ITMS-90208). It's the one file on this repository's release 1.24.2-helix.1. Release 1.24.2 still holds Microsoft's full binary for HelixVoice 2.0.5 and earlier.

## Rebuilding the binary

`tools/build-reduced-ort.sh <onnxruntime checkout at v1.24.2> <work dir>` builds the xcframework and its zip and prints the checksum for `Package.swift`. It needs Xcode 16.2, the Xcode Microsoft built 1.24.2 with, so that outputs on Helix's models match Microsoft's release bit for bit (in Helix's tests on macOS and the iOS Simulator), and a Python venv with `cmake` in it (the release used Python 3.12 and cmake 3.31). The script writes `onnxruntime-libs.zip`: attach it to the release as `onnxruntime-libs-<version>.zip`, the name `Package.swift` downloads. A rebuild never has the release's checksum, because the zip stores file times and ORT embeds the build directory's paths, so compare outputs instead: a rebuild with this script gave the same outputs as the release on Helix's test cases on macOS arm64 and x86_64. If you upload a new zip, update the checksum in `Package.swift`. The full build of five slices takes about 25 minutes on an M4 Pro.

- `tools/required_operators.config`: the operators kept, the same list as Helix's Android SDK plus the NCHWc kernels that the x86_64 slices use. It names the standard ONNX operators at opsets 17, 18 and 21, the opsets of the manifest's models. A model with any other operator, or with a listed operator at an opset whose kernel the list leaves out, fails to load. ORT's optimizer can also fuse listed operators into unlisted ones (such as `QuickGelu` or `SimplifiedLayerNormalization`), so check a new model by loading it with this binary, and add what it needs here before the model ships.
- `tools/apple_framework_build_settings.json`: Microsoft's `default_full_apple_framework_build_settings.json` without Core ML and XNNPACK, plus `FETCHCONTENT_TRY_FIND_PACKAGE_MODE=NEVER` so that the build uses ORT's pinned dependencies and not ones installed on the Mac.
- `tools/make_xcframework.sh` and `tools/prelink_strippable.sh`: the packaging. ORT's own packaging merges each static library into one object that an app's linker can't dead-strip, so the kernels the operator list drops would stay in the app. `prelink_strippable.sh` merges it so they can be stripped. KleidiAI's objects stay separate members of the archive, so about 1,400 `_kai_*` symbols are global (Microsoft's binary exports about 350), and an app that links its own KleidiAI can clash with them.

Licensed under the MIT License, see [LICENSE](LICENSE). ONNX Runtime is a Microsoft project.
