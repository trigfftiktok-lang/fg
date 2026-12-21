import Foundation
import UIKit
import CryptoKit
import Security

/// Configuration for the ATH API v1.1.2 transport.
/// The public APON names are retained so the existing LicenseManager and
/// Objective-C bridge continue to compile without a UI or behavior rewrite.
public final class APONSDKConfig {
    public static var serverURL: String = "https://athcheat.shop"
    public static let verifyEndpoint = "/api/sdk/verify"
    public static let packageToken = "dd5cf680484084b4d9953fff8a098177d61a2e3f4003d806b4c2036320f5300f"
    public static let hmacSecret = "6e0270420352a7f29f95e8982443b1ace050f81c3bf97ba64fbbbb544e39cf5d"
    public static let heartbeatSeconds: Int = 300
    public static let clockSkew: TimeInterval = 300
}

public struct APONLicenseState: Decodable {
    public let valid: Bool
    public let status: String?
    public let package: String?
    public let license: String?
    public let expiresAt: String?
    public let durationDays: Int?
    public let deviceHash: String?
    public let checksLeft: Int?
    public let devicesLeft: Int?
    public let allowInject: Bool
    public let signature: String?
    public let sigV2: String?
    public let ts: Int?
    public let message: String?

    public var isActive: Bool { valid && status != "expired" && status != "banned" }

    public var expiresDate: Date? {
        guard let s = expiresAt else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withDashSeparatorInDate, .withColonSeparatorInTime, .withTimeZone]
        if let date = iso.date(from: s) { return date }
        iso.formatOptions.insert(.withFractionalSeconds)
        if let date = iso.date(from: s) { return date }
        let fallback = DateFormatter()
        fallback.locale = Locale(identifier: "en_US_POSIX")
        fallback.timeZone = TimeZone(secondsFromGMT: 0)
        fallback.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return fallback.date(from: s)
    }
}

public enum APONVerifyError: LocalizedError {
    case noCredentials
    case invalidRequest
    case untrustedResponse
    case keyNotFound
    case banned(String?)
    case expired
    case deviceLimit(Int)
    case rateLimited
    case network(String)
    case serverMessage(String)

    public var errorDescription: String? {
        switch self {
        case .noCredentials: return "SDK is not configured."
        case .invalidRequest: return "Could not create the ATH API request."
        case .untrustedResponse: return "The ATH API response failed its security checks."
        case .keyNotFound: return "License key not found."
        case .banned(let reason): return "License banned." + (reason.map { " " + $0 } ?? "")
        case .expired: return "License expired."
        case .deviceLimit(let count): return "Device limit reached (\(count) devices)."
        case .rateLimited: return "Too many attempts. Try later."
        case .network(let message): return "Connection failed: \(message)"
        case .serverMessage(let message): return message
        }
    }
}

#if swift(>=6.0)
extension APONVerifyError: @retroactive Error {}
#else
extension APONVerifyError: Error {}
#endif

enum APONDeviceID {
    static let service = "com.athcheat.device"
    static let account = "primary"

    static var current: String {
        if let existing = load() { return existing }
        let value = UUID().uuidString
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemAdd(query as CFDictionary, nil)
        return value
    }

    private static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static var hash: String { APONCrypto.sha256(current) }
}

enum APONCrypto {
    static func hmacHex(_ secret: String, _ message: String) -> String {
        let key = SymmetricKey(data: Data(secret.utf8))
        return HMAC<SHA256>.authenticationCode(for: Data(message.utf8), using: key)
            .map { String(format: "%02x", $0) }
            .joined()
    }

    static func sha256(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

private struct ATHAPIResponse: Decodable {
    let ok: Bool
    let status: String?
    let expires: String?
    let request_nonce: String?
    let server_timestamp: Int?
    let response_signature: String?
    let package: String?
    let key: String?
    let device_id: String?
}

public enum APONLicenseSDK {
    @discardableResult
    public static func verify(
        licenseKey key: String,
        completion: @escaping (Result<APONLicenseState, APONVerifyError>) -> Void
    ) -> URLSessionTask? {
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty,
              let url = URL(string: APONSDKConfig.serverURL + APONSDKConfig.verifyEndpoint) else {
            completion(.failure(.invalidRequest))
            return nil
        }

        let deviceID = APONDeviceID.current
        let legacySignature = APONCrypto.hmacHex(
            APONSDKConfig.hmacSecret,
            "\(trimmedKey)|\(deviceID)"
        )
        let body: [String: Any] = [
            "token": APONSDKConfig.packageToken,
            "key": trimmedKey,
            "device_id": deviceID,
            "signature": legacySignature,
            "device_name": UIDevice.current.name,
            "os_info": ProcessInfo.processInfo.operatingSystemVersionString,
            "dylibs": 0
        ]
        guard let bodyData = try? JSONSerialization.data(
            withJSONObject: body,
            options: [.sortedKeys, .withoutEscapingSlashes]
        ) else {
            completion(.failure(.invalidRequest))
            return nil
        }

        let timestamp = String(Int(Date().timeIntervalSince1970))
        let nonce = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let bodyHash = SHA256.hash(data: bodyData)
            .map { String(format: "%02x", $0) }
            .joined()
        let canonical = [
            "ATH-REQUEST-SIGNATURE-V2",
            "POST",
            APONSDKConfig.verifyEndpoint,
            timestamp,
            nonce,
            bodyHash,
            APONSDKConfig.packageToken,
            trimmedKey,
            deviceID
        ].joined(separator: "\n")

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.httpBody = bodyData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("2", forHTTPHeaderField: "X-ATH-Signature-Version")
        request.setValue(timestamp, forHTTPHeaderField: "X-ATH-Timestamp")
        request.setValue(nonce, forHTTPHeaderField: "X-ATH-Nonce")
        request.setValue(bodyHash, forHTTPHeaderField: "X-ATH-Body-SHA256")
        request.setValue(
            APONCrypto.hmacHex(APONSDKConfig.hmacSecret, canonical),
            forHTTPHeaderField: "X-ATH-Signature"
        )

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error {
                completion(.failure(.network(error.localizedDescription)))
                return
            }
            if let http = response as? HTTPURLResponse, http.statusCode == 429 {
                completion(.failure(.rateLimited))
                return
            }
            guard let data,
                  let api = try? JSONDecoder().decode(ATHAPIResponse.self, from: data),
                  api.ok,
                  api.request_nonce == nonce,
                  let serverTime = api.server_timestamp,
                  abs(Date().timeIntervalSince1970 - Double(serverTime)) <= APONSDKConfig.clockSkew,
                  let status = api.status,
                  let expires = api.expires,
                  let deviceHash = api.device_id,
                  let responseSignature = api.response_signature else {
                completion(.failure(.untrustedResponse))
                return
            }

            let responseCanonical = [
                "ATH-RESPONSE-SIGNATURE-V2",
                nonce,
                String(serverTime),
                status,
                api.package ?? "",
                api.key ?? "",
                expires,
                deviceHash
            ].joined(separator: "\n")
            guard APONCrypto.hmacHex(APONSDKConfig.hmacSecret, responseCanonical) == responseSignature else {
                completion(.failure(.untrustedResponse))
                return
            }

            let state = APONLicenseState(
                valid: true,
                status: status,
                package: api.package,
                license: api.key ?? trimmedKey,
                expiresAt: expires,
                durationDays: nil,
                deviceHash: deviceHash,
                checksLeft: nil,
                devicesLeft: nil,
                // The v1.1.2 endpoint authorizes the package via a successful
                // signed response; no local unlock flag is used.
                allowInject: true,
                signature: responseSignature,
                sigV2: responseSignature,
                ts: serverTime,
                message: nil
            )
            completion(.success(state))
        }
        task.resume()
        return task
    }

    @discardableResult
    public static func check(licenseKey key: String, completion: @escaping (Bool) -> Void) -> URLSessionTask? {
        verify(licenseKey: key) { result in
            switch result {
            case .success(let state): completion(state.isActive)
            case .failure: completion(false)
            }
        }
    }
}

@objc(APONSDKResult)
public final class APONSDKResult: NSObject {
    @objc public let valid: Bool
    @objc public let status: String?
    @objc public let packageName: String?
    @objc public let licenseKey: String?
    @objc public let expiresAt: String?
    @objc public let durationDays: Int
    @objc public let deviceHash: String?
    @objc public let checksLeft: Int
    @objc public let allowInject: Bool
    @objc public let message: String?

    @objc public var isActive: Bool { valid && status != "expired" && status != "banned" }

    init(_ state: APONLicenseState) {
        valid = state.valid
        status = state.status
        packageName = state.package
        licenseKey = state.license
        expiresAt = state.expiresAt
        durationDays = state.durationDays ?? 0
        deviceHash = state.deviceHash
        checksLeft = state.checksLeft ?? 0
        allowInject = state.allowInject
        message = state.message
    }
}

@objc(APONSDKBridge)
public final class APONSDKBridge: NSObject {
    @objc public static func configure(withToken token: String, hmacSecret secret: String) {
        // The supplied ATH SDK v1.1.2 uses its signed package configuration.
    }

    @objc public static func configure(withToken token: String, hmacSecret secret: String, serverURL url: String) {
        APONSDKConfig.serverURL = url
    }

    @objc public static func verify(withLicenseKey key: String, completion: @escaping (APONSDKResult?, Error?) -> Void) -> URLSessionTask? {
        APONLicenseSDK.verify(licenseKey: key) { result in
            switch result {
            case .success(let state): completion(APONSDKResult(state), nil)
            case .failure(let error): completion(nil, error)
            }
        }
    }

    @objc public static func check(withLicenseKey key: String, completion: @escaping (Bool) -> Void) -> URLSessionTask? {
        APONLicenseSDK.check(licenseKey: key, completion: completion)
    }

    @objc public static func deviceIDHash() -> String { APONDeviceID.hash }
}
