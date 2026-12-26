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

/// Answers every request with the handler's response, so no network is touched.
private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        let (response, data) = handler(request)
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class AntigravityCloudCallTests: XCTestCase {
    private let token = AntigravityKeychainToken(accessToken: "test-token", refreshToken: nil, expiry: nil)

    override func tearDown() {
        StubURLProtocol.handler = nil
        super.tearDown()
    }

    private func provider(status: Int, body: Data = Data("{}".utf8)) -> AntigravityUsageProvider {
        StubURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, body)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return AntigravityUsageProvider(session: URLSession(configuration: configuration))
    }

    func test_surfaces_expired_login_as_not_configured_on_401() async {
        let provider = provider(status: 401)
        do {
            _ = try await provider.cloudCodeCall(path: "/v1internal:fetchAvailableModels", baseURL: "https://cloud.test", token: token)
            XCTFail("A 401 must throw so the user sees the expired login")
        } catch UsageError.notConfigured(let message) {
            XCTAssertEqual(message, "Antigravity auth expired")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_surfaces_expired_login_as_not_configured_on_403() async {
        let provider = provider(status: 403)
        do {
            _ = try await provider.cloudCodeCall(path: "/v1internal:fetchAvailableModels", baseURL: "https://cloud.test", token: token)
            XCTFail("A 403 must throw so the user sees the expired login")
        } catch UsageError.notConfigured {
            // Expected.
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_returns_body_on_success() async throws {
        let body = Data(#"{"ok":true}"#.utf8)
        let result = try await provider(status: 200, body: body)
            .cloudCodeCall(path: "/v1internal:fetchAvailableModels", baseURL: "https://cloud.test", token: token)
        XCTAssertEqual(result, body)
    }

    func test_returns_nil_on_server_error_without_throwing() async throws {
        let result = try await provider(status: 500)
            .cloudCodeCall(path: "/v1internal:fetchAvailableModels", baseURL: "https://cloud.test", token: token)
        XCTAssertNil(result)
    }
}
