# Deck: rules for coding agents

Native macOS app, Swift 6.2 in Swift 6 language mode, macOS 26, arm64. SwiftPM package, no Xcode project.
`./build.sh` lints, builds and signs build/Deck.app. Keep main always buildable: every push to main is a release.

## Modules (Package.swift enforces the graph)
- DeckCore: models and protocols only, Foundation only, no state. The contract every module builds against.
  Change it only with the architect's approval.
- DeckThings, DeckCalendar, DeckCapture, DeckMeetings, DeckFixtures: adapters. Depend on DeckCore only
  (DeckThings and DeckMeetings may use GRDB). Never on each other.
- DeckState: @Observable stores on the main actor. DeckCore only. No AppKit or SwiftUI.
- DeckUI: SwiftUI views, Tokens and components. DeckCore and DeckState only. No adapters, no I/O.
- DeckActivity: adapter, DeckCore only. The activity log: ring buffer and daily JSONL, ids only on disk.
- DeckAgentIO: adapter, DeckCore only. Dictation, the claude process, the loopback HTTP endpoint, the agent socket
  for outside agents and the `Deck --mcp` stdio bridge to it.
- DeckAgent: DeckCore and DeckState only. Agent ids, screen text, MCP tools and JSON-RPC over the stores.
- Deck: composition root only (panels, hotkeys, settings, permissions, URL scheme, probes). No feature logic.
- No unit tests for now: don't add a test target or write tests.

## Data flow
- adapter -> store -> view. Views send intents to stores; they never call adapters.
- Every user action is a Command in one registry; key handler, hint bar and cmd+K read it.
- Writes are optimistic: show, send, confirm; on failure restore and show one line with Retry.
  Completing a to-do waits ~1.4 s before sending; undo inside that grace sends nothing.
- Card states are enum cases: content, empty, degraded, unavailable(fix). No loading state, no spinners.
  Everything that takes time has a timeout.
- Adapters are actors or Sendable with async APIs. Change signals are AsyncStreams.
  No Combine; NotificationCenter only inside an adapter or the app target.

## Code
- Vocabulary: to-do, event, meeting, transcript, summary, suggested to-do. The type is Todo, never Task.
  Never "commitment" or "action item".
- Nothing personal hard-coded (calendars, tags, people, projects): settings instead.
- Colours, sizes, radii, spacing and durations come from DeckUI/Tokens. A raw number in a view is a bug.
- One type per file; folders by feature. Typed errors per module.
- No force unwrap, try! or as! outside Deck/main.swift.
- Comments are rare: only what code cannot say. No file headers, no doc comments, no commented-out code.
- Log with os.Logger, one category per module. Audio callbacks: no allocation, locks or logging.
- Secrets live in the Keychain only (service com.matejgerek.deck, com.matejgerek.deck.dev in dev builds). Never print or commit them.

## Real data
- Things: read main.sqlite read-only; never write to it. Write through things:/// URLs or AppleScript.
- Read Things and Calendar freely. Create only items titled "Deck test ..." and remove them afterwards.
  Never modify existing to-dos or events.
- Text agents see (MCP instructions, tool descriptions and results, the ⌘C context) never mentions Things: Deck is the only interface agents know.
- `Deck --probe things|calendar` checks an adapter against this Mac. `--fixtures <scenario>` works in dev builds only.

## Repo
- Markdown: this file and a short README.md only.
- Commit subjects are user-facing sentences: Hub turns them into release notes. Work on branches.
