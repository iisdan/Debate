import Foundation

struct EvidenceCandidate: Codable, Identifiable, Sendable {
    var id: String { url.absoluteString }
    let title: String
    let url: URL
    let excerpt: String
    let provider: String
    var status: String { "Unverified source" }
}

enum EvidenceSearch {
    private struct Response: Decodable {
        struct Query: Decodable {
            struct Hit: Decodable {
                let pageid: Int
                let title: String
                let snippet: String
            }
            let search: [Hit]
        }
        let query: Query
    }

    // Discovery only. Search snippets are not proof or verified quotations.
    static func search(_ claim: String) async throws -> [EvidenceCandidate] {
        var components = URLComponents(string: "https://en.wikipedia.org/w/api.php")!
        components.queryItems = [
            .init(name: "action", value: "query"),
            .init(name: "list", value: "search"),
            .init(name: "srsearch", value: String(claim.prefix(300))),
            .init(name: "srlimit", value: "5"),
            .init(name: "format", value: "json")
        ]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 20
        request.setValue("Debate/0.1 (local research prototype)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 1_000_000 else {
            throw URLError(.badServerResponse)
        }
        let hits = try JSONDecoder().decode(Response.self, from: data).query.search
        return hits.map { hit in
            EvidenceCandidate(title: hit.title,
                url: URL(string: "https://en.wikipedia.org/?curid=\(hit.pageid)")!,
                excerpt: hit.snippet.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression),
                provider: "Wikipedia")
        }
    }
}
