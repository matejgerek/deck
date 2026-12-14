import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class SettingsModel {
    public let settings: AppSettings
    public private(set) var calendars: CardState<[CalendarInfo]> = .empty(reason: "No calendars")
    public private(set) var areas: [Area] = []
    public private(set) var storedSecrets: Set<SecretKind> = []
    public private(set) var secretProblem: String?
    public private(set) var permissions: [Permission] = []
    public private(set) var loginItem: LoginItemState = .disabled
    public private(set) var loginItemProblem: String?
    public private(set) var claudePath: String?
    public private(set) var requesting: PermissionKind?
    public private(set) var spending: Spending?
    public private(set) var copiedSetup: AgentSetupKind?
    public private(set) var desktopProblem: String?
    public private(set) var isAddingToDesktop = false
    public var hotKeyProblem: String?
    public let agentSetup: AgentSetup
    public var secretDrafts: [SecretKind: String] = [:]

    private let calendar: any CalendarProvider
    private let secrets: any SecretStore
    private let login: any LoginItemControl
    private let readPermissions: @MainActor () async -> [Permission]
    private let requestPermission: @MainActor (PermissionKind) async -> Void
    private let locateClaude: @MainActor () -> URL?
    private let readSpending: @Sendable () async -> Spending?
    private let readAreas: @Sendable () async -> [Area]
    private let timeout: Duration
    private let activity: ActivityTracker

    public init(
        settings: AppSettings,
        calendar: any CalendarProvider,
        secrets: any SecretStore,
        loginItem: any LoginItemControl,
        timeout: Duration = .seconds(5),
        permissions: @escaping @MainActor () async -> [Permission],
        request: @escaping @MainActor (PermissionKind) async -> Void = { _ in },
        claude: @escaping @MainActor () -> URL? = { nil },
        spending: @escaping @Sendable () async -> Spending? = { nil },
        areas: @escaping @Sendable () async -> [Area] = { [] },
        agentSetup: AgentSetup = .none,
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.agentSetup = agentSetup
        self.settings = settings
        self.calendar = calendar
        self.secrets = secrets
        self.login = loginItem
        self.timeout = timeout
        self.readPermissions = permissions
        self.requestPermission = request
        self.locateClaude = claude
        self.readSpending = spending
        self.readAreas = areas
        self.activity = activity
    }

    public var writableCalendars: [CalendarInfo] {
        guard case let .content(all) = calendars else { return [] }
        return all.filter(\.isWritable)
    }

    public func refresh() async {
        readStoredSecrets()
        loginItem = login.state
        claudePath = locateClaude()?.path(percentEncoded: false)
        update(await readPermissions(), requestedByUser: false)
        await refreshSpending()
        areas = await readAreas()
        let provider = calendar
        let health = await provider.health
        let result: Result<[CalendarInfo], any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) { try await provider.calendars() })
        } catch {
            result = .failure(error)
        }
        calendars = CardResolver.resolve(
            health: health,
            result: result.map { $0.sorted { ($0.source, $0.title) < ($1.source, $1.title) } },
            previous: calendars,
            isEmpty: \.isEmpty,
            emptyReason: "No calendars on this Mac"
        )
    }

    private func readStoredSecrets() {
        storedSecrets = Set(SecretKind.allCases.filter(secrets.contains))
    }

    private func refreshSpending() async {
        let read = readSpending
        if let fresh = try? await Deadline.run(within: timeout, { await read() }) {
            spending = fresh
        }
    }

    public func request(_ kind: PermissionKind) async {
        guard requesting == nil else { return }
        requesting = kind
        await requestPermission(kind)
        requesting = nil
        update(await readPermissions(), requestedByUser: true)
    }

    public func setShown(_ shown: Bool, calendar id: CalendarID) {
        switch calendars {
        case let .content(all), let .degraded(all, _):
            settings.setShown(shown, calendar: id, among: all.map(\.id))
        case .empty, .unavailable:
            return
        }
    }

    public func setShown(_ shown: Bool, area id: AreaID) {
        settings.setShown(shown, area: id, among: areas.map(\.id))
    }

    public func save(_ value: String, for kind: SecretKind) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            try secrets.save(trimmed, for: kind)
            secretProblem = nil
            changed(kind.rawValue, "present")
        } catch {
            secretProblem = "Couldn't save the \(kind.title) in the Keychain"
        }
        readStoredSecrets()
    }

    public func saveDraft(for kind: SecretKind) {
        save(secretDrafts[kind] ?? "", for: kind)
        secretDrafts[kind] = nil
    }

    public func remove(_ kind: SecretKind) {
        do {
            try secrets.remove(kind)
            secretProblem = nil
            changed(kind.rawValue, "absent")
        } catch {
            secretProblem = "Couldn't remove the \(kind.title) from the Keychain"
        }
        readStoredSecrets()
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try login.setEnabled(enabled)
            loginItemProblem = nil
            changed("launchAtLogin", .bool(enabled))
        } catch {
            loginItemProblem = enabled ? "Couldn't add Deck to your login items" : "Couldn't remove Deck from your login items"
        }
        loginItem = login.state
    }

    public func copySetup(_ kind: AgentSetupKind) {
        guard let text = agentSetup.text(for: kind) else { return }
        agentSetup.copy(text)
        copiedSetup = kind
        activity.log("setting.agent_setup_copied", origin: ActivityOrigin.current ?? .user(.click), p: ["kind": .string(kind.rawValue)])
    }

    public func addToClaudeDesktop() async {
        guard !isAddingToDesktop else { return }
        isAddingToDesktop = true
        desktopProblem = await agentSetup.addToClaudeDesktop()
        isAddingToDesktop = false
        activity.log(
            "setting.agent_setup_opened",
            outcome: desktopProblem == nil ? .ok : .failed,
            origin: ActivityOrigin.current ?? .user(.click),
            p: ["kind": "claude_desktop"]
        )
    }

    private func update(_ fresh: [Permission], requestedByUser: Bool) {
        let previous = Dictionary(permissions.map { ($0.kind, $0.state) }, uniquingKeysWith: { first, _ in first })
        permissions = fresh
        guard !previous.isEmpty || requestedByUser else { return }
        for permission in fresh where previous[permission.kind] != permission.state {
            activity.log(
                "permission.changed",
                requestedByUser ? .intent : .system,
                origin: requestedByUser ? ActivityOrigin.current ?? .user(.click) : nil,
                p: [
                    "kind": .string(permission.kind.rawValue.replacingOccurrences(of: "-", with: "_")),
                    "state": .string(permission.state.rawValue),
                    "requested_by_user": .bool(requestedByUser),
                ]
            )
        }
    }

    private func changed(_ key: String, _ value: ActivityValue) {
        activity.log(
            "setting.changed",
            target: .setting(key),
            origin: ActivityOrigin.current ?? .user(.click),
            p: ["key": .string(key), "value": value]
        )
    }
}
