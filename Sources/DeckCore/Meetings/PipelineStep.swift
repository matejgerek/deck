import Foundation

public enum PipelineStep: String, Hashable, Sendable, Codable, CaseIterable {
    case transcript
    case summary
}
