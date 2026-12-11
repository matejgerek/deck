import Foundation

enum ExtractionPrompt {
    static let schema = """
    {"type":"object","additionalProperties":false,"required":["summary","suggestedTodos","speakers","languages"],\
    "properties":{\
    "summary":{"type":"array","items":{"type":"string"}},\
    "suggestedTodos":{"type":"array","items":{"type":"object","additionalProperties":false,\
    "required":["title","due"],"properties":{\
    "title":{"type":"string"},"due":{"type":["string","null"]}}}},\
    "speakers":{"type":"array","items":{"type":"object","additionalProperties":false,\
    "required":["label","name"],"properties":{"label":{"type":"string"},"name":{"type":"string"}}}},\
    "languages":{"type":"array","items":{"type":"string"}}}}
    """

    static let system = """
    You read meeting transcripts and write a short summary and the user's own to-dos. \
    Answer only through the structured output.
    """

    static func instructions(_ input: ExtractionInput) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd (EEEE)"
        let people = input.people.isEmpty ? "unknown" : input.people.joined(separator: ", ")
        let user = input.userName.map { "The user is \($0). " } ?? ""
        return """
        The transcript of the meeting "\(input.title)" held on \(formatter.string(from: input.date)) is on stdin. \
        Invited people: \(people). Lines look like "[hh:mm:ss] speaker-label: text"; the speaker marked (me) is the user. \
        \(user)Speaker labels are automatic and can be wrong: one label may hold two people, and one person may get \
        two labels. When no speaker is marked (me), or the labels look mixed, find the user from how others address \
        them and from what they say about their own work. The transcript may mix Slovak, Czech and English, \
        and some sentences are garbled.

        summary: 3 to 8 short bullet points in English, even when the meeting was in another language. \
        Concrete decisions, numbers, dates and open questions; no filler.

        suggestedTodos: only the user's own to-dos. Go through the whole transcript and collect every moment where \
        the user says they will do something ("I'll send it", "I'll look into it", "my plan for the next two days is"), \
        agrees when asked by name, or is asked together with others ("can you guys check") and does not decline. \
        Leave out what only other people will do, things the user just waits for, meetings and syncs that are \
        already planned, things finished during the meeting, and vague ideas nobody took on. An empty list is fine.
        Write every title the same way, as it would read in a to-do list a week later:
        - English, sentence case, starts with an imperative verb, no full stop at the end.
        - 3 to 8 words. One action per to-do: two different verbs make two to-dos, \
        but several things sent to the same people are one ("Send Anna the contract and slides").
        - Concrete: name the thing and the person, client or project, so it makes sense without the meeting. \
        Use a person's name when the transcript gives it, never "colleague" or "the team" when a name is known.
        - Never the user's name, "I", "me", "my", an owner prefix like "Name:", a date or a time.
        - No parentheses, slashes, quotes, effort estimates or abbreviations the user did not use.
        Good: "Send Anna the signed contract", "Estimate hosting cost for the Acme pilot", \
        "Deploy the billing fix to production".
        Bad: "Peter: Review scope document", "Revise proposal/deck (generalize, add example)", \
        "Follow-up sync after lunch", "Look into it".
        due is YYYY-MM-DD only when the user was given or gave a day, resolved against the meeting date; \
        "today", "right now" or "after this call" mean the meeting date. Otherwise null.

        speakers: map a speaker label to a person's name only when the transcript makes it clear \
        (someone is addressed by name or introduces themselves). Leave out labels you are unsure about.
        languages: the languages spoken, as ISO 639-1 codes, most used first.
        """
    }
}
