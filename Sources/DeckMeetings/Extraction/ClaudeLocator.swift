import Foundation

public enum ClaudeLocator {
    public static func executable() -> URL? {
        ClaudeExtractor.locate()
    }
}
