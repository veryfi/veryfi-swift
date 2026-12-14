import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct VeryfiCredentials {
    let clientId: String
    let username: String
    let apiKey: String
}

public class Client: NetworkManager {
    
    /// Init Client.
    /// - Parameters:
    ///   - clientId: Your client id from veryfi-hub.
    ///   - username: Your username from veryfi-hub.
    ///   - apiKey: Your api key from veryfi-hub.
    ///   - apiVersion: Api version to use, by default "v8".
    public init(clientId: String, username: String, apiKey: String, apiVersion: String = "v8") {
        let credentials = VeryfiCredentials(clientId: clientId, username: username, apiKey: apiKey)
        super.init(credentials: credentials, apiVersion: apiVersion)
    }

    /// Init Client with a client-scoped (`vrfk_`) API key, which authenticates as a Bearer token
    /// and needs no username.
    /// - Parameters:
    ///   - clientId: Your client id from veryfi-hub.
    ///   - apiKey: Your client-scoped api key (starts with `vrfk_`).
    ///   - apiVersion: Api version to use, by default "v8".
    public convenience init(clientId: String, apiKey: String, apiVersion: String = "v8") {
        self.init(clientId: clientId, username: "", apiKey: apiKey, apiVersion: apiVersion)
    }
}
