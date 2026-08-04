//
//  GetSongBPMService.swift
//  metr
//

import Foundation

/// Looks up songs and their tempo via getsongbpm.com.
///
/// The search endpoint returns matches without tempo; getting a BPM means a
/// second request per song. Those per-result requests run concurrently so a
/// search doesn't feel like it's fetching serially, and are capped at
/// `maxResults` so one query can't fan out into dozens of requests.
///
/// Per their API terms, using this service requires a visible credit to
/// GetSongBPM.com somewhere in the app — see the footer in `LibraryView`.
enum GetSongBPMService {
    enum ServiceError: Error {
        case invalidURL
        case requestFailed
    }

    private static let baseURL = URL(string: "https://api.getsongbpm.com")!
    private static let maxResults = 15

    static func search(for query: String) async throws -> [Song] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let matches = try await searchResults(for: trimmed).prefix(maxResults)

        // Tempo fetches run in parallel, but results are reassembled in the
        // search API's original (relevance) order rather than completion order.
        return try await withThrowingTaskGroup(of: (Int, Song?).self) { group in
            for (index, match) in matches.enumerated() {
                group.addTask {
                    let song = try? await songDetail(id: match.id.value)
                    return (index, song)
                }
            }

            var songsByIndex: [Int: Song] = [:]
            for try await (index, song) in group {
                if let song {
                    songsByIndex[index] = song
                }
            }
            return matches.indices.compactMap { songsByIndex[$0] }
        }
    }

    private static func searchResults(for query: String) async throws -> [SearchResult] {
        // NOTE: "song" is the best-attested value for `type` across the
        // third-party clients this was reverse-engineered from (the
        // official docs blocked automated fetches) — if searches come back
        // empty against a real key, try "both" or "multi" here first.
        let url = try makeURL(path: "search/", extra: [
            URLQueryItem(name: "type", value: "song"),
            URLQueryItem(name: "lookup", value: query),
        ])

        let (data, response) = try await URLSession.shared.data(from: url)
        try validate(response)

        return try JSONDecoder().decode(SearchResponse.self, from: data).search
    }

    private static func songDetail(id: String) async throws -> Song {
        let url = try makeURL(path: "song/", extra: [
            URLQueryItem(name: "id", value: id),
        ])

        let (data, response) = try await URLSession.shared.data(from: url)
        try validate(response)

        let detail = try JSONDecoder().decode(SongDetailResponse.self, from: data).song
        return Song(title: detail.title, artist: detail.artist.name, bpm: detail.tempo.value)
    }

    private static func makeURL(path: String, extra: [URLQueryItem]) throws -> URL {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw ServiceError.invalidURL
        }
        components.queryItems = [URLQueryItem(name: "api_key", value: Secrets.getSongBPMAPIKey)] + extra
        guard let url = components.url else { throw ServiceError.invalidURL }
        return url
    }

    private static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ServiceError.requestFailed
        }
    }
}

// MARK: - Wire format

private struct SearchResponse: Decodable {
    let search: [SearchResult]
}

private struct SearchResult: Decodable {
    let id: FlexibleString
}

private struct SongDetailResponse: Decodable {
    let song: SongDetail
}

private struct SongDetail: Decodable {
    let title: String
    let artist: ArtistRef
    let tempo: FlexibleInt
}

private struct ArtistRef: Decodable {
    let name: String
}

/// getsongbpm.com's exact response types weren't verifiable ahead of time
/// (see the note above), so `id` and `tempo` decode leniently — as either a
/// JSON string or a JSON number — rather than risk the whole search failing
/// on a wrong type guess.
private struct FlexibleString: Decodable {
    let value: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let stringValue = try? container.decode(String.self) {
            value = stringValue
        } else if let intValue = try? container.decode(Int.self) {
            value = String(intValue)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unrecognized id format")
        }
    }
}

private struct FlexibleInt: Decodable {
    let value: Int

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let intValue = try? container.decode(Int.self) {
            value = intValue
        } else if let doubleValue = try? container.decode(Double.self) {
            value = Int(doubleValue.rounded())
        } else {
            let stringValue = try container.decode(String.self)
            guard let parsed = Int(stringValue) ?? Double(stringValue).map({ Int($0.rounded()) }) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Unrecognized tempo format: \(stringValue)"
                )
            }
            value = parsed
        }
    }
}
