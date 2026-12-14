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
}
