import XCTest
@testable import VeryfiSDK

/// Verifies Authorization header selection: legacy `apikey` vs client-scoped Bearer keys.
final class AuthTest: XCTestCase {

    private func headers(username: String, apiKey: String) -> [String: String] {
        return Client(clientId: "cid", username: username, apiKey: apiKey).getHeaders()
    }

    func testLegacyApikeyHeader() {
        let headers = headers(username: "user", apiKey: "legacykey")
        XCTAssertEqual(headers["Authorization"], "apikey user:legacykey")
        XCTAssertEqual(headers["Client-Id"], "cid")
    }

    func testBearerHeaderWithoutUsername() {
        // Client-scoped keys (vrfk_ prefix) authenticate as a Bearer token, no username needed.
        let headers = Client(clientId: "cid", apiKey: "vrfk_abc123").getHeaders()
        XCTAssertEqual(headers["Authorization"], "Bearer vrfk_abc123")
        XCTAssertEqual(headers["Client-Id"], "cid")
    }

    func testBearerHeaderIgnoresUsername() {
        XCTAssertEqual(headers(username: "user", apiKey: "vrfk_xyz")["Authorization"], "Bearer vrfk_xyz")
    }

    func testPrefixMustBeAtStart() {
        // `vrfk_` must be the exact prefix; anywhere else (or another case) means a legacy key.
        XCTAssertEqual(headers(username: "user", apiKey: "xvrfk_abc")["Authorization"], "apikey user:xvrfk_abc")
        XCTAssertEqual(headers(username: "user", apiKey: "abc_vrfk_")["Authorization"], "apikey user:abc_vrfk_")
        XCTAssertEqual(headers(username: "user", apiKey: "VRFK_abc")["Authorization"], "apikey user:VRFK_abc")
        XCTAssertEqual(headers(username: "user", apiKey: "vrfk")["Authorization"], "apikey user:vrfk")
    }

    func testBearerKeyRejectedOnNonV8() {
        let client = Client(clientId: "cid", apiKey: "vrfk_abc123", apiVersion: "v7")
        guard case .unsupportedApiVersion(let message)? = client.configurationError() else {
            return XCTFail("vrfk_ key with v7 should be rejected")
        }
        XCTAssertTrue(message.contains("Client-scoped (vrfk_) API keys only work with API v8"))

        // Requests fail immediately with that error and never reach the network.
        let expectation = expectation(description: "request rejected")
        client.getDocuments(withCompletion: { result in
            if case .failure(.unsupportedApiVersion(let msg)) = result {
                XCTAssertEqual(msg, message)
            } else {
                XCTFail("Expected unsupportedApiVersion, got \(result)")
            }
            expectation.fulfill()
        })
        wait(for: [expectation], timeout: 1)
    }

    func testBearerKeyAllowedOnV8() {
        XCTAssertNil(Client(clientId: "cid", apiKey: "vrfk_abc123").configurationError())
        XCTAssertNil(Client(clientId: "cid", apiKey: "vrfk_abc123", apiVersion: "v8").configurationError())
    }

    func testLegacyKeyAllowedOnV7() {
        let client = Client(clientId: "cid", username: "user", apiKey: "legacykey", apiVersion: "v7")
        XCTAssertNil(client.configurationError())
        XCTAssertEqual(client.getHeaders()["Authorization"], "apikey user:legacykey")
    }
}
