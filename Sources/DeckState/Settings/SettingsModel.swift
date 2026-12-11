import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class SettingsModel {
    public let settings: AppSettings
    public private(set) var calendars: CardState<[CalendarInfo]> = .empty(reason: "No calendars")
    public private(set) var storedSecrets: Set<SecretKind> = []
    public private(set) var secretProblem: String?
    public private(set) var permissions: [Permission] = []
    public private(set) var loginItem: LoginItemState = .disabled
    public private(set) var loginItemProblem: String?
    public private(set) var claudePath: String?
    public private(set) var requesting: PermissionKind?
    public private(set) var spending: Spending?
    public var hotKeyProblem: String?
    public var secretDrafts: [SecretKind: String] = [:]

    private let calendar: any CalendarProvider
    private let secrets: any SecretStore
    private let login: any LoginItemControl
    private let readPermissions: @MainActor () async -> [Permission]
    private let requestPermission: @MainActor (PermissionKind) async -> Void
    private let locateClaude: @MainActor () -> URL?
    private let readSpending: @Sendable () async -> Spending?
    private let timeout: Duration

    public init(
        settings: AppSettings,
        calendar: any CalendarProvider,
        secrets: any SecretStore,
        loginItem: any LoginItemControl,
        timeout: Duration = .seconds(5),
        permissions: @escaping @MainActor () async -> [Permission],
        request: @escaping @MainActor (PermissionKind) async -> Void = { _ in },
        claude: @escaping @MainActor () -> URL? = { nil },
        spending: @escaping @Sendable () async -> Spending? = { nil }
    ) {
        self.settings = settings
        self.calendar = calendar
        self.secrets = secrets
        self.login = loginItem
        self.timeout = timeout
        self.readPermissions = permissions
        self.requestPermission = request
        self.locateClaude = claude
        self.readSpending = spending
    }

    public var writableCalendars: [CalendarInfo] {
        guard case let .content(all) = calendars else { return [] }
        return all.filter(\.isWritable)
    }

    public func refresh() async {
        storedSecrets = Set(SecretKind.allCases.filter(secrets.contains))
        loginItem = login.state
        claudePath = locateClaude()?.path(percentEncoded: false)
        permissions = await readPermissions()
        await refreshSpending()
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

    public func refreshSetup() async {
        storedSecrets = Set(SecretKind.allCases.filter(secrets.contains))
        claudePath = locateClaude()?.path(percentEncoded: false)
        permissions = await readPermissions()
        await refreshSpending()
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
        permissions = await readPermissions()
    }

    public func setShown(_ shown: Bool, calendar id: CalendarID) {
        switch calendars {
        case let .content(all), let .degraded(all, _):
            settings.setShown(shown, calendar: id, among: all.map(\.id))
        case .empty, .unavailable:
            return
        }
    }

    public func save(_ value: String, for kind: SecretKind) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            try secrets.save(trimmed, for: kind)
            secretProblem = nil
        } catch {
            secretProblem = "Couldn't save the \(kind.title) in the Keychain"
        }
        storedSecrets = Set(SecretKind.allCases.filter(secrets.contains))
    }

    public func saveDraft(for kind: SecretKind) {
        save(secretDrafts[kind] ?? "", for: kind)
        secretDrafts[kind] = nil
    }

    public func remove(_ kind: SecretKind) {
        do {
            try secrets.remove(kind)
            secretProblem = nil
        } catch {
            secretProblem = "Couldn't remove the \(kind.title) from the Keychain"
        }
        storedSecrets = Set(SecretKind.allCases.filter(secrets.contains))
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try login.setEnabled(enabled)
            loginItemProblem = nil
        } catch {
            loginItemProblem = enabled ? "Couldn't add Deck to your login items" : "Couldn't remove Deck from your login items"
        }
        loginItem = login.state
    }
}
