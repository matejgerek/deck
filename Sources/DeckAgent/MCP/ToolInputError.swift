import Foundation

enum ToolInputError {
    static func describe(_ error: any Error, tool: String) -> String {
        guard let error = error as? DecodingError else {
            return "Couldn't read the arguments for \(tool). Check them against the tool's schema and call it again."
        }
        let problem: String
        switch error {
        case let .keyNotFound(key, context):
            problem = "\(path(context.codingPath + [key])) is missing"
        case let .typeMismatch(type, context):
            problem = "\(path(context.codingPath)) should be \(name(of: type))"
        case let .valueNotFound(type, context):
            problem = "\(path(context.codingPath)) should be \(name(of: type)), not null"
        case let .dataCorrupted(context):
            problem = context.codingPath.isEmpty ? "the arguments aren't a JSON object" : "\(path(context.codingPath)) isn't valid"
        @unknown default:
            problem = "the arguments don't match the schema"
        }
        return "Nothing was done: \(problem). Fix it and call \(tool) again."
    }

    private static func path(_ keys: [any CodingKey]) -> String {
        let parts = keys.map { key in key.intValue.map { "[\($0)]" } ?? "." + key.stringValue }
        let joined = parts.joined()
        return joined.hasPrefix(".") ? String(joined.dropFirst()) : (joined.isEmpty ? "the input" : joined)
    }

    private static func name(of type: Any.Type) -> String {
        switch type {
        case is String.Type: "text"
        case is Int.Type, is Double.Type: "a number"
        case is Bool.Type: "true or false"
        default: type == [String].self ? "a list of text" : "a list or an object"
        }
    }
}
