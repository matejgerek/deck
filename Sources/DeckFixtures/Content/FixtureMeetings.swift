import DeckCore
import Foundation

enum FixtureMeetings {
    private static let transcriptUSDPerMinute = 0.0021
    private static let summaryUSD = 0.012

    static func make(_ scenario: FixtureScenario, on day: FixtureDay) -> [MeetingDetail] {
        guard scenario != .empty, scenario != .noMeetings else { return [] }
        let specs = scenario == .busyDay ? busy(base) : base
        let details = specs.map { detail($0, on: day) }
        return scenario == .evening ? [failed(on: day)] + details : details
    }

    static func recorded(_ meeting: Meeting) -> MeetingDetail {
        let day = FixtureDay(Date(), calendar: .current)
        var spec = fresh
        spec.id = meeting.id.rawValue
        var result = detail(spec, on: day)
        result.meeting = meeting
        result.meeting.languages = spec.languages
        result.meeting.state = .ready
        result.meeting.pendingSuggestions = result.suggestions.count
        return result
    }

    private static func failed(on day: FixtureDay) -> MeetingDetail {
        var result = detail(FixtureMeetingSpec(
            id: "v1", title: "Supplier call", daysFromToday: 0, hour: 17, minutes: 24, event: nil,
            people: ["You", "Lukas"], languages: [], summary: [], suggestions: [], transcript: []
        ), on: day)
        result.summary = nil
        result.transcript = nil
        result.cost = nil
        result.meeting.state = .failed(.transcript, reason: "The transcription service didn't answer in time")
        return result
    }

    private static func detail(_ spec: FixtureMeetingSpec, on day: FixtureDay) -> MeetingDetail {
        let suggestions = spec.suggestions.enumerated().map { index, item in
            SuggestedTodo(
                id: SuggestionID("\(spec.id)-s\(index + 1)"),
                title: item.title,
                owner: item.owner == "You" ? .me : .other(item.owner),
                due: day.next(item.due),
                state: state(item, index: index, meeting: spec.id)
            )
        }
        let meeting = Meeting(
            id: MeetingID(spec.id),
            title: spec.title,
            start: day.at(spec.hour, 0, daysFromToday: spec.daysFromToday),
            duration: .seconds(spec.minutes * 60),
            event: spec.event.map(EventID.init(rawValue:)),
            people: spec.people,
            languages: spec.languages,
            state: .ready,
            pendingSuggestions: suggestions.filter { $0.state == .pending }.count,
            audioFolder: FileManager.default.temporaryDirectory.appending(path: "DeckFixtures/\(spec.id)")
        )
        return MeetingDetail(
            meeting: meeting,
            summary: MeetingSummary(points: spec.summary),
            transcript: transcript(spec.transcript),
            suggestions: suggestions,
            cost: CostBreakdown(transcriptUSD: Double(spec.minutes) * transcriptUSDPerMinute, summaryUSD: summaryUSD)
        )
    }

    private static func state(_ item: FixtureSuggestionSpec, index: Int, meeting: String) -> SuggestionState {
        switch item.status {
        case .pending: .pending
        case .skipped: .skipped
        case .approved: .added(TodoID(item.title == "Share Figma link with Tomáš" ? "t6" : "\(meeting)-added-\(index + 1)"))
        }
    }

    private static func transcript(_ lines: [(String, String, String)]) -> Transcript {
        let starts = lines.map { seconds($0.0) }
        return Transcript(lines: lines.enumerated().map { index, line in
            let start = starts[index]
            let end = index + 1 < starts.count ? starts[index + 1] : start + 5
            return TranscriptLine(
                speaker: Speaker(name: line.1, isMe: line.1 == "You"),
                start: .seconds(start),
                end: .seconds(end),
                text: line.2
            )
        })
    }

    private static func seconds(_ stamp: String) -> Int {
        let parts = stamp.split(separator: ":").compactMap { Int($0) }
        return parts.count == 2 ? parts[0] * 60 + parts[1] : 0
    }

    private static func busy(_ specs: [FixtureMeetingSpec]) -> [FixtureMeetingSpec] {
        specs.map { spec in
            var spec = spec
            switch spec.id {
            case "e1":
                spec.suggestions += [
                    FixtureSuggestionSpec("Review Tomáš’s calendar sync PR", "You", "Today"),
                    FixtureSuggestionSpec("Update onboarding copy", "Petra", "Fri"),
                ]
            case "m1":
                spec.suggestions = [
                    FixtureSuggestionSpec("Send pricing proposal to Martin", "You", "Fri"),
                    FixtureSuggestionSpec("Update invoice contact to Eva", "You", "Jan"),
                    FixtureSuggestionSpec("Prepare Q1 capacity plan", "You", "Thu"),
                    FixtureSuggestionSpec("Confirm volumes in writing", "Martin K.", "Wed"),
                ]
            case "m2":
                spec.suggestions = [
                    FixtureSuggestionSpec("Set up a recurring Friday design review", "You", "Wed"),
                    FixtureSuggestionSpec("Share onboarding research with Petra", "You", "Tue"),
                ]
            case "m3":
                spec.suggestions = [
                    FixtureSuggestionSpec("Schedule final rounds for both candidates", "You", "Mon"),
                    FixtureSuggestionSpec("Prepare the take-home task", "Ondrej", "Fri"),
                    FixtureSuggestionSpec("Send decline emails to other candidates", "You", "Wed"),
                    FixtureSuggestionSpec("Book a room for final rounds", "Jana", "Mon"),
                ]
            default:
                break
            }
            return spec
        }
    }

    private static let fresh = FixtureMeetingSpec(
        id: "fresh", title: "Design sync", daysFromToday: 0, hour: 11, minutes: 42, event: nil,
        people: ["You", "Petra", "Tomáš"], languages: ["sk", "cs", "en"],
        summary: [
            "Agreed: v1 ships the overlay with all three calendars visible, no filtering.",
            "Tomáš is worried about blur performance on older Macs; a solid fallback is acceptable.",
            "Next review on Friday with a clickable build.",
        ],
        suggestions: [
            FixtureSuggestionSpec("Write up the keyboard map for the overlay", "You", "Thu"),
            FixtureSuggestionSpec("Send Petra the calendar sync latency numbers", "You", "Today"),
            FixtureSuggestionSpec("Prototype a solid-colour fallback for blur", "Tomáš", "Fri"),
        ],
        transcript: [
            ("00:02", "Petra", "Dobre, poďme na overlay. Máme všetky tri kalendáre?"),
            ("00:09", "You", "Áno, osobný a dva pracovné. Sync je do dvoch minút."),
            ("00:21", "Tomáš", "Já bych se jen bál toho bluru na starších Macích."),
            ("00:30", "Tomáš", "Zkusím do pátku udělat fallback bez bluru."),
            ("00:34", "You", "Fair. I will send you the latency numbers today, Petra."),
            ("00:41", "Petra", "Super. A keyboard mapu napíšeš do štvrtka?"),
            ("00:47", "You", "Jo, do štvrtka."),
        ]
    )

    private static let base: [FixtureMeetingSpec] = [
        FixtureMeetingSpec(
            id: "e1", title: "Daily standup", daysFromToday: 0, hour: 9, minutes: 15, event: "e1",
            people: ["You", "Petra", "Tomáš", "Jana"], languages: ["sk", "en"],
            summary: [
                "Onboarding PR is ready for review, merge planned for Wednesday.",
                "Analytics export is still missing two fields that Petra needs.",
                "Jana will unblock staging access today.",
            ],
            suggestions: [
                FixtureSuggestionSpec("Share Figma link with Tomáš", "You", "Today", .approved),
                FixtureSuggestionSpec("Check analytics export fields for Petra", "You", "Thu"),
                FixtureSuggestionSpec("Send staging credentials", "Jana", "Today"),
            ],
            transcript: [
                ("00:04", "Petra", "Ráno. Onboarding PR je hotový, môže sa na to niekto pozrieť?"),
                ("00:11", "You", "Yes, I will review it today. And I owe Tomáš the Figma link."),
                ("00:19", "Petra", "Ešte ten analytics export, chýbajú mi tam dve polia."),
                ("00:26", "You", "Ok, pozriem sa na to do štvrtka."),
                ("00:31", "Jana", "Staging credentials pošlem ešte dnes."),
            ]
        ),
        FixtureMeetingSpec(
            id: "m1", title: "Kovac Logistics weekly", daysFromToday: -1, hour: 14, minutes: 52, event: nil,
            people: ["You", "Martin K.", "Eva"], languages: ["sk", "en"],
            summary: [
                "Q1 volumes expected 20% higher; they want a pricing proposal by Friday.",
                "Invoice contact changes to Eva from January.",
            ],
            suggestions: [
                FixtureSuggestionSpec("Send pricing proposal to Martin", "You", "Fri", .approved),
                FixtureSuggestionSpec("Update invoice contact to Eva", "You", "Jan", .skipped),
            ],
            transcript: [
                ("00:03", "Martin K.", "Dobrý deň, poďme rovno na objemy na Q1."),
                ("00:12", "You", "Sure. What are you expecting?"),
                ("00:18", "Martin K.", "Tak o dvadsať percent viac. Potrebujeme cenovú ponuku do piatku."),
            ]
        ),
        FixtureMeetingSpec(
            id: "m2", title: "1:1 with Petra", daysFromToday: -1, hour: 10, minutes: 31, event: nil,
            people: ["You", "Petra"], languages: ["sk"],
            summary: [
                "Petra wants to own the onboarding redesign end to end.",
                "Agreed on a weekly design review on Fridays.",
            ],
            suggestions: [FixtureSuggestionSpec("Set up a recurring Friday design review", "You", "Wed", .approved)],
            transcript: [
                ("00:05", "Petra", "Chcela by som si zobrať celý onboarding."),
                ("00:14", "You", "Super, poďme na to. Dáme si review každý piatok?"),
            ]
        ),
        FixtureMeetingSpec(
            id: "m3", title: "Hiring sync", daysFromToday: -5, hour: 15, minutes: 25, event: nil,
            people: ["You", "Jana", "Ondrej"], languages: ["cs", "en"],
            summary: ["Two backend candidates move to the final round.", "Ondrej prepares the take-home task."],
            suggestions: [
                FixtureSuggestionSpec("Schedule final rounds for both candidates", "You", "Mon", .approved),
                FixtureSuggestionSpec("Prepare the take-home task", "Ondrej", "Fri", .approved),
            ],
            transcript: [
                ("00:02", "Jana", "Máme dva kandidáty do finále."),
                ("00:09", "Ondrej", "I can prepare the take-home by Friday."),
            ]
        ),
        FixtureMeetingSpec(
            id: "m4", title: "Daily standup", daysFromToday: -5, hour: 9, minutes: 14, event: nil,
            people: ["You", "Petra", "Tomáš", "Jana"], languages: ["sk", "en"],
            summary: ["Release slipped by one day because of the calendar sync bug."],
            suggestions: [FixtureSuggestionSpec("Write release notes for the sync fix", "You", "Fri", .approved)],
            transcript: [("00:04", "Tomáš", "Release posunieme o deň, kvôli tomu sync bugu.")]
        ),
    ]
}
