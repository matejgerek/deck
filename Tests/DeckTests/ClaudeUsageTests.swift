@testable import DeckMeetings
import Foundation
import Testing

struct ClaudeUsageTests {
    private let sample = """
    {"type":"result","subtype":"success","is_error":false,"duration_ms":1381,"num_turns":1,"result":"OK",
    "stop_reason":"end_turn","session_id":"1cd696e7-aef2-4913-9a97-2e67c50ff8e8","total_cost_usd":0.197883,
    "usage":{"input_tokens":2,"cache_creation_input_tokens":197872,"cache_read_input_tokens":0,"output_tokens":4,
    "output_tokens_details":{"thinking_tokens":0},"server_tool_use":{"web_search_requests":0,"web_fetch_requests":0},
    "service_tier":"standard","cache_creation":{"ephemeral_1h_input_tokens":197872,"ephemeral_5m_input_tokens":0}},
    "modelUsage":{"claude-haiku-5-5":{"inputTokens":2,"outputTokens":4,"cacheReadInputTokens":0,
    "cacheCreationInputTokens":197872,"webSearchRequests":0,"costUSD":0.197883,"contextWindow":1000000,
    "maxOutputTokens":128000,"canonicalModel":"claude-haiku-5-5","provider":"firstParty","costBasis":"list"}},
    "permission_denials":[],"terminal_reason":"completed"}
    """

    @Test func readsTheReportedCostAndTokens() throws {
        let usage = try #require(ClaudeUsage.parse(Data(sample.utf8)))
        #expect(usage.costUSD == 0.197883)
        #expect(usage.model == "claude-haiku-5-5")
        #expect(usage.inputTokens == 197_874)
        #expect(usage.outputTokens == 4)
    }

    @Test func picksTheModelThatCostTheMost() throws {
        let output = """
        {"total_cost_usd":0.03,"usage":{"input_tokens":10,"output_tokens":5},
        "modelUsage":{"claude-haiku-5-5":{"costUSD":0.001},"claude-sonnet-5":{"costUSD":0.029}}}
        """
        #expect(ClaudeUsage.parse(Data(output.utf8))?.model == "claude-sonnet-5")
    }

    @Test func keepsTheCostOfAFailedRun() {
        let output = #"{"type":"result","subtype":"error_max_turns","is_error":true,"total_cost_usd":0.02}"#
        let usage = ClaudeUsage.parse(Data(output.utf8))
        #expect(usage?.costUSD == 0.02)
        #expect(usage?.model == nil)
        #expect(usage?.inputTokens == 0)
    }

    @Test func ignoresOutputWithoutACost() {
        #expect(ClaudeUsage.parse(Data(#"{"result":"OK"}"#.utf8)) == nil)
        #expect(ClaudeUsage.parse(Data("claude: command failed".utf8)) == nil)
    }
}
