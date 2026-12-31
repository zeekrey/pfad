import Foundation

enum PfadStreamMessage: Sendable {
    case snapshot(FullSnapshotDTO)
    case state(StateEventPayload)
    case live(LiveSnapshotDTO)
    case messages(MessagesEventPayload)
}

enum PfadAPIError: LocalizedError, Sendable {
    case invalidURL
    case unauthorized
    case serverError(Int, String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Sprite URL."
        case .unauthorized:
            return "Unauthorized (401/302). Check your Sprites Bearer token in Settings."
        case .serverError(let code, let message):
            return "Server returned HTTP \(code): \(message)"
        case .emptyResponse:
            return "Unexpected empty response from Sprite."
        }
    }
}

final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        // Sprites private URL redirects to sprites.dev/auth when unauthenticated.
        return nil
    }
}

struct PfadAPI: Sendable {
    let baseURLString: String
    let token: String

    private static let sharedDelegate = NoRedirectDelegate()
    private static let sharedSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 45
        config.timeoutIntervalForResource = 60 * 60
        config.waitsForConnectivity = true
        return URLSession(configuration: config, delegate: sharedDelegate, delegateQueue: nil)
    }()

    private func makeRequest(
        path: String,
        method: String = "GET",
        contentType: String? = nil,
        body: Data? = nil
    ) throws -> URLRequest {
        let cleanedBase = baseURLString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(cleanedBase)\(path)") else {
            throw PfadAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedToken.isEmpty {
            request.setValue("Bearer \(trimmedToken)", forHTTPHeaderField: "Authorization")
        }
        if let contentType {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        request.httpBody = body
        return request
    }

    private func performData(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await Self.sharedSession.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw PfadAPIError.emptyResponse
        }
        if http.statusCode == 401 || http.statusCode == 403 || (300...399).contains(http.statusCode) {
            throw PfadAPIError.unauthorized
        }
        guard (200...299).contains(http.statusCode) else {
            let bodyText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PfadAPIError.serverError(http.statusCode, bodyText)
        }
        return data
    }

    func fetchHealth() async throws -> HealthResponse {
        let req = try makeRequest(path: "/health")
        let data = try await performData(req)
        return try JSONDecoder().decode(HealthResponse.self, from: data)
    }

    func fetchState() async throws -> FullSnapshotDTO {
        let req = try makeRequest(path: "/state")
        let data = try await performData(req)
        return try JSONDecoder().decode(FullSnapshotDTO.self, from: data)
    }

    func submitCheckin(message: String, requestId: String = UUID().uuidString) async throws -> CheckinResponse {
        let payload = try JSONSerialization.data(withJSONObject: [
            "message": message,
            "requestId": requestId
        ])
        let req = try makeRequest(path: "/checkin", method: "POST", contentType: "application/json", body: payload)
        let data = try await performData(req)
        return try JSONDecoder().decode(CheckinResponse.self, from: data)
    }

    func updateStep(stepId: String, status: String, note: String? = nil) async throws -> StepCompleteResponse {
        var obj: [String: Any] = ["status": status]
        if let note { obj["note"] = note }
        let payload = try JSONSerialization.data(withJSONObject: obj)
        let encoded = stepId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? stepId
        let req = try makeRequest(path: "/steps/\(encoded)/complete", method: "POST", contentType: "application/json", body: payload)
        let data = try await performData(req)
        return try JSONDecoder().decode(StepCompleteResponse.self, from: data)
    }

    func abortRun() async throws {
        let req = try makeRequest(path: "/abort", method: "POST")
        _ = try await performData(req)
    }

    func resetConversation() async throws {
        let req = try makeRequest(path: "/reset", method: "POST")
        _ = try await performData(req)
    }

    func transcribe(audioData: Data, contentType: String = "audio/wav") async throws -> TranscriptionResult {
        let req = try makeRequest(path: "/transcribe", method: "POST", contentType: contentType, body: audioData)
        let data = try await performData(req)
        return try JSONDecoder().decode(TranscriptionResult.self, from: data)
    }

    func fetchArtifactText(name: String) async throws -> String {
        let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
        let req = try makeRequest(path: "/artifacts/\(encoded)")
        let data = try await performData(req)
        return String(data: data, encoding: .utf8) ?? ""
    }

    func streamEvents() -> AsyncThrowingStream<PfadStreamMessage, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    var req = try makeRequest(path: "/events")
                    req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    let (bytes, response) = try await Self.sharedSession.bytes(for: req)
                    guard let http = response as? HTTPURLResponse else {
                        throw PfadAPIError.emptyResponse
                    }
                    if http.statusCode == 401 || http.statusCode == 403 || (300...399).contains(http.statusCode) {
                        throw PfadAPIError.unauthorized
                    }
                    guard (200...299).contains(http.statusCode) else {
                        throw PfadAPIError.serverError(http.statusCode, "SSE stream failed")
                    }

                    var currentEvent = ""
                    var dataLines: [String] = []
                    let decoder = JSONDecoder()

                    for try await line in bytes.lines {
                        if Task.isCancelled { break }
                        if line.isEmpty {
                            if !currentEvent.isEmpty && !dataLines.isEmpty {
                                let jsonString = dataLines.joined(separator: "\n")
                                if let jsonData = jsonString.data(using: .utf8) {
                                    switch currentEvent {
                                    case "snapshot":
                                        if let payload = try? decoder.decode(FullSnapshotDTO.self, from: jsonData) {
                                            continuation.yield(.snapshot(payload))
                                        }
                                    case "state":
                                        if let payload = try? decoder.decode(StateEventPayload.self, from: jsonData) {
                                            continuation.yield(.state(payload))
                                        }
                                    case "live":
                                        if let payload = try? decoder.decode(LiveSnapshotDTO.self, from: jsonData) {
                                            continuation.yield(.live(payload))
                                        }
                                    case "messages":
                                        if let payload = try? decoder.decode(MessagesEventPayload.self, from: jsonData) {
                                            continuation.yield(.messages(payload))
                                        }
                                    default:
                                        break
                                    }
                                }
                            }
                            currentEvent = ""
                            dataLines.removeAll(keepingCapacity: true)
                            continue
                        }

                        if line.hasPrefix(":") { continue }
                        if line.hasPrefix("event:") {
                            currentEvent = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
                        } else if line.hasPrefix("data:") {
                            let part = line.dropFirst(5)
                            dataLines.append(part.hasPrefix(" ") ? String(part.dropFirst()) : String(part))
                        }
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}
