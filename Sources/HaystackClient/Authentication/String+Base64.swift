import Foundation

extension String {
    func encodeBase64Standard() -> String {
        return Data(utf8).base64EncodedString()
    }

    func decodeBase64Standard() throws -> String {
        guard let data = Data(base64Encoded: self) else {
            throw Base64DecodingError.invalidBase64
        }
        guard let string = String(data: data, encoding: .utf8) else {
            throw Base64DecodingError.nonUTF8Bytes
        }
        return string
    }

    func encodeBase64UrlSafe() -> String {
        encodeBase64Standard()
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "=", with: "")
    }

    func decodeBase64UrlSafe() throws -> String {
        var base64 = replacingOccurrences(of: "_", with: "/")
            .replacingOccurrences(of: "-", with: "+")
        // Add necessary `=` padding
        let trailingCharCount = base64.count % 4
        if trailingCharCount != 0 {
            base64.append(String(repeating: "=", count: 4 - trailingCharCount))
        }
        return try base64.decodeBase64Standard()
    }
}

enum Base64DecodingError: Error {
    case invalidBase64
    case nonUTF8Bytes
}
