import Foundation

struct GeminiError: Hashable, Sendable {
    var message: String
    var quota: String?
    var retryDelay: Double?

    init(_ data: Data) {
        let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let error = root?["error"] as? [String: Any]
        let text = (error?["message"] as? String) ?? "no message"
        message = String(text.split(separator: "\n").first.map(String.init)?.prefix(200) ?? "no message")
        let details = (error?["details"] as? [[String: Any]]) ?? []
        var quotas: [String] = []
        for detail in details {
            let type = (detail["@type"] as? String) ?? ""
            if type.hasSuffix("RetryInfo"), let delay = detail["retryDelay"] as? String {
                retryDelay = Double(delay.trimmingCharacters(in: CharacterSet(charactersIn: "s ")))
            }
            for violation in (detail["violations"] as? [[String: Any]]) ?? [] {
                if let id = (violation["quotaId"] as? String) ?? (violation["quotaMetric"] as? String) {
                    let value = (violation["quotaValue"] as? String).map { "=\($0)" } ?? ""
                    quotas.append(id + value)
                }
            }
        }
        quota = quotas.isEmpty ? nil : quotas.joined(separator: ", ")
    }

    var summary: String {
        [message, quota.map { "quota \($0)" }, retryDelay.map { "retry in \(Int($0)) s" }]
            .compactMap { $0 }
            .joined(separator: "; ")
    }
}
