import DeckCore
import Foundation

struct ProbeArguments: Sendable {
    var folder: URL?
    var excerpt: Double?
    var step: PipelineStep?
    var cache: URL?
    var base: URL?
    var budget = 1.0
    var languages: [String] = []
    var userName: String?
    var model: String?
    var title: String?
    var people: [String] = []
    var search: String?
    var rebuild = false
    var keepFillers = false

    init(_ arguments: [String]) {
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            let value = index + 1 < arguments.count ? arguments[index + 1] : nil
            switch argument {
            case "--excerpt": excerpt = value.flatMap(Double.init)
            case "--step": step = value.flatMap(PipelineStep.init(rawValue:))
            case "--cache": cache = value.map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
            case "--base": base = value.map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath, isDirectory: true) }
            case "--budget": budget = value.flatMap(Double.init) ?? budget
            case "--user": userName = value
            case "--model": model = value
            case "--title": title = value
            case "--people": people = value.map { $0.split(separator: ",").map(String.init) } ?? []
            case "--search": search = value
            case "--keep-fillers":
                keepFillers = true
                index += 1
                continue
            case "--rebuild":
                rebuild = true
                index += 1
                continue
            case "--languages": languages = value.map { $0.split(separator: ",").map(String.init) } ?? []
            default:
                folder = URL(fileURLWithPath: (argument as NSString).expandingTildeInPath, isDirectory: true)
                index += 1
                continue
            }
            index += 2
        }
    }
}
