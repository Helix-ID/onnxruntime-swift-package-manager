// swift-tools-version: 5.9

// Copyright (c) Microsoft Corporation. All rights reserved.
// Licensed under the MIT License.
//
// ONNX Runtime 1.24.2 for Swift Package Manager, as used by Helix's iOS SDK (HelixVoice).
//
// The Objective-C bindings in objectivec/ are Microsoft's, from microsoft/onnxruntime-swift-package-manager tag 1.24.2
// (commit b7fb7f7), unchanged. The binary is ONNX Runtime 1.24.2 built by Helix from Microsoft's v1.24.2 source with
// only the operators of the models in HelixVoice's manifest (tools/required_operators.config) and only the CPU
// execution provider, which is all HelixVoice uses. tools/build-reduced-ort.sh rebuilds it with Xcode 16.2, like
// Microsoft's release, and on those models it gives the same outputs as Microsoft's 1.24.2, bit for bit, in Helix's
// tests on macOS and the iOS Simulator. A model with an operator outside the list, or at an opset whose kernel the list
// leaves out, fails to load, and ORT's optimizer can fuse listed operators into ones outside it: load a new model with
// this binary and add what it needs to the list before the model ships.
//
// The binary is a LIBRARY-format xcframework. Framework bundles get embedded in the app with a generated stub dylib
// that App Store Connect rejects (ITMS-90208); a library-format xcframework is link-only, so nothing is embedded.

import PackageDescription

let package = Package(
    name: "onnxruntime",
    platforms: [.iOS(.v15), .macOS(.v14)],
    products: [
        .library(name: "onnxruntime", type: .static, targets: ["OnnxRuntimeBindings"]),
    ],
    targets: [
        .target(name: "OnnxRuntimeBindings",
                dependencies: ["onnxruntime"],
                path: "objectivec",
                cxxSettings: [.define("SPM_BUILD")]),
        .testTarget(name: "OnnxRuntimeBindingsTests",
                    dependencies: ["OnnxRuntimeBindings"],
                    path: "swift/OnnxRuntimeBindingsTests",
                    resources: [.copy("Resources/single_add.onnx")]),
        .binaryTarget(name: "onnxruntime",
                      url: "https://github.com/Helix-ID/onnxruntime-swift-package-manager/releases/download/1.24.2-helix.1/onnxruntime-libs-1.24.2-helix.1.zip",
                      checksum: "1bba9000da28c1b3b231768cf81e109eed74e349202f7fab7dcc3187175f0807"),
    ],
    cxxLanguageStandard: .cxx17
)
