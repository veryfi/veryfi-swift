//
//  File.swift
//  
//
//  Created by Diego Giraldo on 20/01/22.
//

import Foundation

struct Constants {
    static let packageVersion = "1.6.0"
    /// Prefix identifying client-scoped API keys, which authenticate as a Bearer token (no username).
    static let bearerKeyPrefix = "vrfk_"
    /// The only API version that accepts client-scoped (`vrfk_`) keys.
    static let bearerKeyApiVersion = "v8"
}
