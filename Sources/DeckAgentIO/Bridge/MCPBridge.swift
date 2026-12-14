import Foundation

public enum MCPBridge {
    public static func run(bundleID: String, app: URL?) -> Int32 {
        signal(SIGPIPE, SIG_IGN)
        let link = BridgeLink(path: AgentSocket.url(bundleID: bundleID).path(percentEncoded: false), app: app)
        return link.run()
    }
}
