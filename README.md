# Deck

A keyboard-first macOS daily cockpit: today's Things to-dos, today's calendar and, later, meeting
transcripts with suggested to-dos, in one full-screen overlay. Press ⌘⇧O to show or hide it.

Deck runs in the background with no Dock icon. It reads Things from its database (read-only) and your
calendars through EventKit.

## Build

Needs macOS 26 on Apple silicon and the Command Line Tools (Xcode is not required).

```sh
./build.sh                                       # dev build: build/Deck.app, bundle id com.matejgerek.deck.dev
HUB_VERSION=0.1.1 ./build.sh                     # release build
```

Dev builds accept a few extra flags:

```sh
build/Deck.app/Contents/MacOS/Deck --fixtures busyDay   # freeNow, inMeeting, quietDay, evening, busyDay, empty, noMeetings, unavailable, failing
build/Deck.app/Contents/MacOS/Deck --probe things       # prints today's to-dos as JSON
build/Deck.app/Contents/MacOS/Deck --probe quiet <meetingFolder>   # replays a recording through the quiet auto-stop rule
open -W --stdout /dev/stdout build/Deck.app --args --probe calendar
```

`Deck --mcp` (any build) is a stdio MCP server for Claude Code, Claude Desktop, Codex or Cursor: it
forwards to the running Deck over `~/Library/Application Support/<bundle id>/mcp.sock` and opens Deck when
needed. Settings › Use Deck from your agents has the setup commands.

Releases ship through [Hub](https://github.com/matejgerek/hub): every push to `main` publishes one.
