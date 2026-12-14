import AppKit
import DeckAgentIO

let options = LaunchOptions(arguments: CommandLine.arguments)

if options.mcp {
    exit(MCPBridge.run(bundleID: BuildFlavor.bundleID, app: Bundle.main.bundleURL))
}

if let probe = options.probe {
    exit(await Probe.run(probe, arguments: options.probeArguments))
}

let app = NSApplication.shared

if let path = options.snapshot, let scenario = options.fixtures, BuildFlavor.isDevelopment {
    let status = await OverlaySnapshot.render(scenario, to: URL(fileURLWithPath: path))
    ClaudeRunner.terminateAll()
    exit(status)
}
let delegate = AppDelegate(options: options)
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
