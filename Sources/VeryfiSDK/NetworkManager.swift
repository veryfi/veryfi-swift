import Foundation
#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

public enum APIError: Error {
    case internalError
    case serverError
    case parsingError
    /// The client's configuration can't be used with the requested API version,
    /// e.g. a client-scoped (`vrfk_`) key with an API version other than v8.
    case unsupportedApiVersion(String)
}

extension APIError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .internalError: return "Internal error building the request"
        case .serverError: return "Server error"
        case .parsingError: return "Error parsing the response"
        case .unsupportedApiVersion(let message): return message
        }
    }
}

enum Method: String {
    case GET
    case POST
    case PUT
    case DELETE
}

enum Endpoint: String {
    case documents = "/partner/documents/"
    case anyDocuments = "/partner/any-documents/"
    case bankStatements = "/partner/bank-statements/"
    case w2s = "/partner/w2s/"
    case w9s = "/partner/w9s/"
    case w8BenE = "/partner/w-8ben-e/"
    case classify = "/partner/classify/"
    case split = "/partner/documents-set/"
    case checks = "/partner/checks/"
    case contracts = "/partner/contracts/"
}

public class NetworkManager {
    let credentials: VeryfiCredentials
    let apiVersion: String
    let baseUrl = "https://api.veryfi.com/api/"
    let session = URLSession.shared
    
    init(credentials: VeryfiCredentials, apiVersion:String) {
        self.credentials = credentials
        self.apiVersion = apiVersion
    }
    
    private func getUrl() -> String {
        return self.baseUrl + self.apiVersion
    }
    
    func getHeaders() -> [String:String] {
        // Client-scoped keys (vrfk_ prefix) authenticate as a Bearer token and need no username;
        // all other keys use the legacy `apikey <username>:<key>` format.
        let authorization = self.credentials.apiKey.hasPrefix(Constants.bearerKeyPrefix)
            ? "Bearer \(self.credentials.apiKey)"
            : "apikey \(self.credentials.username):\(self.credentials.apiKey)"
        let headers = [
            "User-Agent": "Veryfi-Swift/\(Constants.packageVersion)",
            "Accept": "application/json",
            "Content-Type": "application/json",
            "Client-Id": self.credentials.clientId,
            "Authorization": authorization
        ]
        return headers
    }
    
    /// Client-scoped (`vrfk_`) keys are only accepted by API v8; any other version is rejected
    /// before a request is sent. Legacy keys work with any version.
    func configurationError() -> APIError? {
        if self.credentials.apiKey.hasPrefix(Constants.bearerKeyPrefix)
            && self.apiVersion != Constants.bearerKeyApiVersion {
            return .unsupportedApiVersion(
                "Client-scoped (vrfk_) API keys only work with API \(Constants.bearerKeyApiVersion); this client uses \(self.apiVersion)")
        }
        return nil
    }

    func request(method: Method, route: Endpoint, queryItems: [URLQueryItem]? = nil, uploadData: Data? = nil, body: Data? = nil, queryItem: String? = "", completion: @escaping (Result<Data, APIError>) -> Void) {
        if let error = self.configurationError() {
            completion(.failure(error))
            return
        }
        let headers = self.getHeaders()
        var apiUrl = "\(self.getUrl())\(route.rawValue)"
        if let queryItem = queryItem, queryItem != "" {
            apiUrl = apiUrl + queryItem + "/"
        }
        var urlComponents = URLComponents(string: apiUrl)
        if let queryItems = queryItems, !queryItems.isEmpty {
            urlComponents?.queryItems = queryItems
        }
        
        guard let url = urlComponents?.url else {
            completion(.failure(.internalError))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.allHTTPHeaderFields = headers
        if (body != nil) {
            request.httpBody = body
        }
        if let uploadData = uploadData {
            session.uploadTask(with: request, from: uploadData, completionHandler: { data, response, error -> Void in
                self.processResponse(data: data, error: error, response: response, completion: completion)
            }).resume()
        } else {
            session.dataTask(with: request, completionHandler: { data, response, error -> Void in
                self.processResponse(data: data, error: error, response: response, completion: completion)
            }).resume()
        }
    }
    
    func processResponse(data: Data?, error: Error?, response: URLResponse?, completion: @escaping (Result<Data, APIError>) -> Void) {

        guard error == nil, let data = data, let response = response as? HTTPURLResponse, (200 ..< 499) ~= response.statusCode else {
            completion(.failure(.serverError))
            return
        }
        completion(.success(data))
        return
    }
}
