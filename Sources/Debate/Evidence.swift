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
    static func wikipedia(_ claim: String) async throws -> [EvidenceCandidate] {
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

extension EvidenceSearch {
    private struct Crossref: Decodable {
        struct Message: Decodable {
            struct Work: Decodable {
                let DOI: String
                let title: [String]?
                let abstract: String?
                let type: String?
            }
            let items: [Work]
        }
        let message: Message
    }
    static func scholarly(_ claim: String) async throws -> [EvidenceCandidate] {
        var components = URLComponents(string: "https://api.crossref.org/works")!
        components.queryItems = [.init(name: "query.bibliographic", value: String(claim.prefix(300))), .init(name: "rows", value: "5"), .init(name: "select", value: "DOI,title,abstract,type")]
        var req = URLRequest(url: components.url!)
        req.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: req)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 2_000_000 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Crossref.self, from: data).message.items.compactMap { work in
            guard let title = work.title?.first, let url = URL(string: "https://doi.org/" + work.DOI) else { return nil }
            return EvidenceCandidate(title: title, url: url, excerpt: String((work.abstract ?? "No abstract provided.").replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression).prefix(6000)), provider: "Crossref • " + (work.type ?? "work"))
        }
    }
    static func search(_ claim: String) async throws -> [EvidenceCandidate] {
        async let papers = try? scholarly(claim)
        async let background = try? wikipedia(claim)
        let (p, b) = await (papers, background)
        guard p != nil || b != nil else { throw URLError(.cannotConnectToHost) }
        return (p ?? []) + (b ?? [])
    }
}
