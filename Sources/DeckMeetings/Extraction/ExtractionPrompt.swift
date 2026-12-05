import Foundation

enum ExtractionPrompt {
    static let schema = """
    {"type":"object","additionalProperties":false,"required":["summary","suggestedTodos","speakers","languages"],\
    "properties":{\
    "summary":{"type":"array","items":{"type":"string"}},\
    "suggestedTodos":{"type":"array","items":{"type":"object","additionalProperties":false,\
    "required":["title","ownerIsMe","ownerName","due"],"properties":{\
    "title":{"type":"string"},"ownerIsMe":{"type":"boolean"},\
    "ownerName":{"type":["string","null"]},"due":{"type":["string","null"]}}}},\
    "speakers":{"type":"array","items":{"type":"object","additionalProperties":false,\
    "required":["label","name"],"properties":{"label":{"type":"string"},"name":{"type":"string"}}}},\
    "languages":{"type":"array","items":{"type":"string"}}}}
    """

    static let system = """
    You read meeting transcripts and write a short summary and suggested to-dos for the person marked (me). \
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
        \(user)When no speaker is marked (me), decide from names and context, and prefer ownerIsMe false when unsure. \
        The transcript may mix Slovak, Czech and English.

        summary: 3 to 8 short bullet points in English, even when the meeting was in another language. \
        Concrete decisions, numbers, dates and open questions; no filler.
        suggestedTodos: things someone agreed or was asked to do after the meeting. A short imperative title in English. \
        ownerIsMe is true when the user (me) is the one to do it; otherwise ownerName is the person's name if it is known, \
        else their speaker label. due is YYYY-MM-DD only when a day or date was stated, resolved against the meeting date; \
        otherwise null. Leave out vague ideas. An empty list is fine.
        speakers: map a speaker label to a person's name only when the transcript makes it clear \
        (someone is addressed by name or introduces themselves). Leave out labels you are unsure about.
        languages: the languages spoken, as ISO 639-1 codes, most used first.
        """
    }
}
