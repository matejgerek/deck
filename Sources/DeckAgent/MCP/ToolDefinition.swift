import Foundation

struct ToolDefinition: Sendable {
    let name: String
    let title: String
    let description: String
    let properties: JSONValue
    let required: [String]
    let readOnly: Bool
    let idempotent: Bool

    var json: JSONValue { json(properties) }

    var voiceJSON: JSONValue {
        guard !readOnly, case var .object(fields) = properties else { return json }
        fields[DoneLine.argument] = Self.text(DoneLine.description)
        return json(.object(fields))
    }

    private func json(_ properties: JSONValue) -> JSONValue {
        var schema: [String: JSONValue] = ["type": "object", "properties": properties]
        if !required.isEmpty { schema["required"] = .array(required.map(JSONValue.string)) }
        return [
            "name": .string(name),
            "title": .string(title),
            "description": .string(description),
            "inputSchema": .object(schema),
            "annotations": [
                "readOnlyHint": .bool(readOnly),
                "destructiveHint": false,
                "idempotentHint": .bool(idempotent),
                "openWorldHint": false,
            ],
        ]
    }

    static func text(_ description: String) -> JSONValue {
        ["type": "string", "description": .string(description)]
    }

    static func texts(_ description: String) -> JSONValue {
        ["type": "array", "items": ["type": "string"], "description": .string(description)]
    }

    static func list(of item: JSONValue, required: [String], description: String) -> JSONValue {
        [
            "type": "array", "minItems": 1, "maxItems": 30, "description": .string(description),
            "items": ["type": "object", "required": .array(required.map(JSONValue.string)), "properties": item],
        ]
    }
}
