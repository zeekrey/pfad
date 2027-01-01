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
    case providerNotConfigured(message: String, provider: String?, manageUrl: String?)
    case serverError(Int, String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Sprite URL."
        case .unauthorized:
            return "Unauthorized (401/302). Check your Sprites Bearer token in Settings."
        case .providerNotConfigured(let message, _, _):
            return message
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
        config.timeoutIntervalForRequest = 120
        config.timeoutIntervalForResource = 60 * 60
        return URLSession(configuration: config, delegate: sharedDelegate, delegateQueue: nil)
    }()

    private var session: URLSession { Self.sharedSession }

    private func makeRequest(
        path: String,
        method: String = "GET",
        contentType: String? = nil,
        body: Data? = nil,
        timeout: TimeInterval? = nil
    ) throws -> URLRequest {
        let cleanedBase = baseURLString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(cleanedBase)\(path)") else {
            throw PfadAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if let timeout {
            request.timeoutInterval = timeout
        }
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
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw PfadAPIError.emptyResponse
        }
        if http.statusCode == 401 || http.statusCode == 403 || (300...399).contains(http.statusCode) {
            throw PfadAPIError.unauthorized
        }
        guard (200...299).contains(http.statusCode) else {
            if let payload = try? JSONDecoder().decode(ProviderErrorPayload.self, from: data) {
                if payload.code == "PROVIDER_NOT_CONFIGURED"
                    || (http.statusCode == 400 && (payload.provider != nil || payload.manageUrl != nil)) {
                    throw PfadAPIError.providerNotConfigured(
                        message: payload.error,
                        provider: payload.provider,
                        manageUrl: payload.manageUrl
                    )
                }
                throw PfadAPIError.serverError(http.statusCode, payload.error)
            }
            let bodyText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PfadAPIError.serverError(http.statusCode, bodyText)
        }
        return data
    }

    private func encodePathComponent(_ raw: String) -> String {
        raw.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? raw
    }

    // MARK: - Health & Snapshot

    func fetchHealth() async throws -> HealthResponse {
        let req = try makeRequest(path: "/health", timeout: 30)
        let data = try await performData(req)
        return try JSONDecoder().decode(HealthResponse.self, from: data)
    }

    func fetchState() async throws -> FullSnapshotDTO {
        let req = try makeRequest(path: "/state", timeout: 30)
        let data = try await performData(req)
        return try JSONDecoder().decode(FullSnapshotDTO.self, from: data)
    }

    // MARK: - Providers & Settings

    func fetchProviders() async throws -> ProvidersResponse {
        let req = try makeRequest(path: "/providers", timeout: 30)
        let data = try await performData(req)
        return try JSONDecoder().decode(ProvidersResponse.self, from: data)
    }

    func setProvider(_ provider: String) async throws -> ProviderUpdateResponse {
        let payload = try JSONSerialization.data(withJSONObject: ["provider": provider])
        let req = try makeRequest(
            path: "/settings/provider",
            method: "POST",
            contentType: "application/json",
            body: payload,
            timeout: 30
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(ProviderUpdateResponse.self, from: data)
    }

    func saveCustomInstructions(_ customInstructions: String) async throws -> StateUpdateResponse {
        let payload = try JSONSerialization.data(withJSONObject: ["customInstructions": customInstructions])
        let req = try makeRequest(
            path: "/settings/instructions",
            method: "PUT",
            contentType: "application/json",
            body: payload,
            timeout: 30
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(StateUpdateResponse.self, from: data)
    }

    // MARK: - Goal Planning & Quest CRUD

    func generateGoalPlan(
        goalTitle: String,
        goalDescription: String?,
        additionalContext: String?
    ) async throws -> GoalPlanResponse {
        var obj: [String: Any] = ["goalTitle": goalTitle]
        if let goalDescription, !goalDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            obj["goalDescription"] = goalDescription
        }
        if let additionalContext, !additionalContext.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            obj["additionalContext"] = additionalContext
        }
        let payload = try JSONSerialization.data(withJSONObject: obj)
        let req = try makeRequest(
            path: "/goal/plan",
            method: "POST",
            contentType: "application/json",
            body: payload,
            timeout: 120
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(GoalPlanResponse.self, from: data)
    }

    func createQuest(
        title: String,
        description: String?,
        difficulty: String?,
        milestoneId: String?
    ) async throws -> QuestMutationResponse {
        var obj: [String: Any] = ["title": title]
        if let description { obj["description"] = description }
        if let difficulty { obj["difficulty"] = difficulty }
        if let milestoneId, !milestoneId.isEmpty { obj["milestoneId"] = milestoneId }
        let payload = try JSONSerialization.data(withJSONObject: obj)
        let req = try makeRequest(
            path: "/quests",
            method: "POST",
            contentType: "application/json",
            body: payload,
            timeout: 30
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(QuestMutationResponse.self, from: data)
    }

    func replaceQuests(_ quests: [QuestTodoItem]) async throws -> StateUpdateResponse {
        struct ReplaceQuestsBody: Encodable {
            let quests: [QuestTodoItem]
        }
        let payload = try JSONEncoder().encode(ReplaceQuestsBody(quests: quests))
        let req = try makeRequest(
            path: "/quests",
            method: "PUT",
            contentType: "application/json",
            body: payload,
            timeout: 30
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(StateUpdateResponse.self, from: data)
    }

    func updateQuest(
        id: String,
        title: String? = nil,
        description: String? = nil,
        difficulty: String? = nil,
        status: String? = nil,
        order: Int? = nil,
        partialNote: String? = nil,
        milestoneId: String? = nil,
        clearMilestone: Bool = false
    ) async throws -> QuestMutationResponse {
        var obj: [String: Any] = [:]
        if let title { obj["title"] = title }
        if let description { obj["description"] = description }
        if let difficulty { obj["difficulty"] = difficulty }
        if let status { obj["status"] = status }
        if let order { obj["order"] = order }
        if let partialNote { obj["partialNote"] = partialNote }
        if clearMilestone {
            obj["milestoneId"] = NSNull()
        } else if let milestoneId {
            obj["milestoneId"] = milestoneId
        }
        let payload = try JSONSerialization.data(withJSONObject: obj)
        let encoded = encodePathComponent(id)
        let req = try makeRequest(
            path: "/quests/\(encoded)",
            method: "PATCH",
            contentType: "application/json",
            body: payload,
            timeout: 30
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(QuestMutationResponse.self, from: data)
    }

    func deleteQuest(id: String) async throws -> StateUpdateResponse {
        let encoded = encodePathComponent(id)
        let req = try makeRequest(path: "/quests/\(encoded)", method: "DELETE", timeout: 30)
        let data = try await performData(req)
        return try JSONDecoder().decode(StateUpdateResponse.self, from: data)
    }

    func updateStep(stepId: String, status: String, note: String? = nil) async throws -> StepCompleteResponse {
        var obj: [String: Any] = ["status": status]
        if let note { obj["note"] = note }
        let payload = try JSONSerialization.data(withJSONObject: obj)
        let encoded = encodePathComponent(stepId)
        let req = try makeRequest(
            path: "/steps/\(encoded)/complete",
            method: "POST",
            contentType: "application/json",
            body: payload,
            timeout: 30
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(StepCompleteResponse.self, from: data)
    }

    // MARK: - Screenshots (Box / Sprite Storage)

    func uploadQuestScreenshot(
        questId: String,
        imageBase64: String,
        mimeType: String,
        filename: String?,
        caption: String?
    ) async throws -> ScreenshotUploadResponse {
        var obj: [String: Any] = [
            "imageBase64": imageBase64,
            "mimeType": mimeType
        ]
        if let filename, !filename.isEmpty { obj["filename"] = filename }
        if let caption, !caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            obj["caption"] = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let payload = try JSONSerialization.data(withJSONObject: obj)
        let encoded = encodePathComponent(questId)
        let req = try makeRequest(
            path: "/quests/\(encoded)/screenshot",
            method: "POST",
            contentType: "application/json",
            body: payload,
            timeout: 90
        )
        let data = try await performData(req)
        return try JSONDecoder().decode(ScreenshotUploadResponse.self, from: data)
    }

    func fetchScreenshotData(filename: String) async throws -> Data {
        let encoded = encodePathComponent(filename)
        let req = try makeRequest(path: "/screenshots/\(encoded)", timeout: 45)
        return try await performData(req)
    }

    // MARK: - Coach, Voice & Artifacts

    func submitCheckin(message: String, requestId: String = UUID().uuidString) async throws -> CheckinResponse {
        let payload = try JSONSerialization.data(withJSONObject: [
            "message": message,
            "requestId": requestId
        ])
        let req = try makeRequest(path: "/checkin", method: "POST", contentType: "application/json", body: payload)
        let data = try await performData(req)
        return try JSONDecoder().decode(CheckinResponse.self, from: data)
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
        let encoded = encodePathComponent(name)
        let req = try makeRequest(path: "/artifacts/\(encoded)")
        let data = try await performData(req)
        return String(data: data, encoding: .utf8) ?? ""
    }

    // MARK: - Server-Sent Events

    func streamEvents() -> AsyncThrowingStream<PfadStreamMessage, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    var req = try makeRequest(path: "/events")
                    req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    let (bytes, response) = try await session.bytes(for: req)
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
                    var lineBuffer = Data()
                    let decoder = JSONDecoder()

                    func dispatchIfReady() {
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
                    }

                    func processLine(_ rawLine: String) {
                        if rawLine.isEmpty {
                            dispatchIfReady()
                            return
                        }
                        if rawLine.hasPrefix(":") { return }
                        if rawLine.hasPrefix("event:") {
                            currentEvent = rawLine.dropFirst(6).trimmingCharacters(in: .whitespaces)
                        } else if rawLine.hasPrefix("data:") {
                            let part = rawLine.dropFirst(5)
                            dataLines.append(part.hasPrefix(" ") ? String(part.dropFirst()) : String(part))
                        }
                    }

                    // Parse raw bytes instead of `bytes.lines` because `AsyncBytes.lines`
                    // skips empty lines, which are required SSE event delimiters (`\n\n`).
                    for try await byte in bytes {
                        if Task.isCancelled { break }
                        if byte == 0x0A { // '\n'
                            if lineBuffer.last == 0x0D { // strip trailing '\r'
                                lineBuffer.removeLast()
                            }
                            let line = String(decoding: lineBuffer, as: UTF8.self)
                            lineBuffer.removeAll(keepingCapacity: true)
                            processLine(line)
                        } else {
                            lineBuffer.append(byte)
                        }
                    }

                    if !lineBuffer.isEmpty {
                        if lineBuffer.last == 0x0D {
                            lineBuffer.removeLast()
                        }
                        processLine(String(decoding: lineBuffer, as: UTF8.self))
                    }
                    dispatchIfReady()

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
