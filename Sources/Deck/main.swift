import AppKit

let options = LaunchOptions(arguments: CommandLine.arguments)

if let probe = options.probe {
    exit(await Probe.run(probe, arguments: options.probeArguments))
}

let app = NSApplication.shared

if let path = options.snapshot, let scenario = options.fixtures, BuildFlavor.isDevelopment {
    exit(await OverlaySnapshot.render(scenario, to: URL(fileURLWithPath: path)))
}
let delegate = AppDelegate(options: options)
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
