import Foundation

@MainActor
public enum AgentToolCatalog {
    public static var titles: [(name: String, title: String)] {
        ToolRunner.all.map { ($0.definition.name, $0.definition.title) }
    }
}
