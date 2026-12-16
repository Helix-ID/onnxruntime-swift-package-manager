// Copyright (c) Microsoft Corporation. All rights reserved.
// Licensed under the MIT License.

import XCTest
import Foundation
@testable import OnnxRuntimeBindings

final class SwiftOnnxRuntimeBindingsTests: XCTestCase {
    let modelPath: String = Bundle.module.url(forResource: "single_add", withExtension: "onnx")!.path

    func testGetVersionString() throws {
        do {
            let version = ORTVersion()
            XCTAssertNotNil(version)
        } catch let error {
            XCTFail(error.localizedDescription)
        }
    }

    func testCreateSession() throws {
        do {
            let env = try ORTEnv(loggingLevel: ORTLoggingLevel.verbose)
            let options = try ORTSessionOptions()
            try options.setLogSeverityLevel(ORTLoggingLevel.verbose)
            try options.setIntraOpNumThreads(1)
            // Create the ORTSession
            _ = try ORTSession(env: env, modelPath: modelPath, sessionOptions: options)
        } catch let error {
            XCTFail(error.localizedDescription)
        }
    }

    // Helix: no Core ML or XNNPACK tests, this build has only the CPU execution provider. The model is an Add at
    // opset 17, an operator the reduced build keeps.
}
