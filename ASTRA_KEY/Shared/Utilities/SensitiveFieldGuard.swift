import Foundation
import UIKit

/// Evaluates UITextInputTraits to block AI processing on password, OTP, and financial fields.
public enum SensitiveFieldGuard {
    public static func isSensitive(proxy: TextDocumentProxyProtocol) -> Bool {
        if proxy.isSecureTextEntry {
            return true
        }
        guard let contentType = proxy.textContentType else {
            return false
        }
        return isSensitiveContentType(contentType)
    }

    public static func isSensitive(traits: UITextInputTraits) -> Bool {
        if traits.isSecureTextEntry == true {
            return true
        }
        if let contentType = traits.textContentType ?? nil, isSensitiveContentType(contentType) {
            return true
        }
        return false
    }

    public static func isSensitiveContentType(_ contentType: UITextContentType) -> Bool {
        var sensitiveTypes: Set<UITextContentType> = [
            .password,
            .newPassword,
            .oneTimeCode,
            .creditCardNumber
        ]
        if #available(iOS 17.0, *) {
            sensitiveTypes.insert(.creditCardSecurityCode)
            sensitiveTypes.insert(.creditCardExpiration)
            sensitiveTypes.insert(.creditCardExpirationMonth)
            sensitiveTypes.insert(.creditCardExpirationYear)
            sensitiveTypes.insert(.creditCardName)
        }
        return sensitiveTypes.contains(contentType)
    }
}
