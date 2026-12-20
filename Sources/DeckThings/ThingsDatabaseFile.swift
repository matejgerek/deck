import Foundation

struct ThingsDatabaseFile: Equatable {
    let path: String
    private let fileNumber: Int

    init?(_ url: URL) {
        path = url.path(percentEncoded: false)
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
              let number = attributes[.systemFileNumber] as? Int else { return nil }
        fileNumber = number
    }
}
