/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 */

import Foundation
import XCTest
@testable import Atoll

final class AntigravityKeychainParseTests: XCTestCase {
    private let provider = AntigravityUsageProvider()

    func test_emptyOrWhitespaceYieldsNoToken() {
        XCTAssertNil(provider.extractToken(from: "   \n"))
    }

    func test_bareStringIsTreatedAsAccessToken() {
        let token = provider.extractToken(from: " ya29.abc \n")
        XCTAssertEqual(token?.accessToken, "ya29.abc")
        XCTAssertNil(token?.refreshToken)
    }

    func test_nestedTokenObjectIsUnwrapped() {
        let raw = #"{"token":{"access_token":"at","refresh_token":"rt","expiry":"2030-01-01T00:00:00Z"}}"#
        let token = provider.extractToken(from: raw)
        XCTAssertEqual(token?.accessToken, "at")
        XCTAssertEqual(token?.refreshToken, "rt")
        XCTAssertNotNil(token?.expiry)
    }

    func test_camelCaseKeysAreAccepted() {
        let token = provider.extractToken(from: #"{"accessToken":"at2","refreshToken":"rt2","expiresAt":"2030-01-01T00:00:00Z"}"#)
        XCTAssertEqual(token?.accessToken, "at2")
        XCTAssertEqual(token?.refreshToken, "rt2")
    }

    func test_goKeyringBase64PrefixIsDecoded() {
        let json = #"{"access_token":"decoded"}"#
        let encoded = Data(json.utf8).base64EncodedString()
        XCTAssertEqual(provider.extractToken(from: "go-keyring-base64:" + encoded)?.accessToken, "decoded")
    }
}
