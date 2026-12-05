import Foundation

enum DeepLink: String {
    case show
    case settings

    init?(url: URL) {
        guard url.scheme?.lowercased() == "deck", let host = url.host()?.lowercased() else { return nil }
        self.init(rawValue: host)
    }
}
