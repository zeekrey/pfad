import Foundation
import SwiftUI

enum PfadTab: String, CaseIterable, Identifiable {
    case today = "Today"
    case progress = "Path"
    case checkin = "Coach"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .today: return "sun.horizon.fill"
        case .progress: return "mountain.2.fill"
        case .checkin: return "bubble.left.and.text.bubble.right.fill"
        }
    }
}

enum ConnectionStatus: Equatable {
    case connecting
    case connected
    case unauthorized
    case disconnected(String)

    var label: String {
        switch self {
        case .connecting: return "Connecting…"
        case .connected: return "Connected"
        case .unauthorized: return "Token needed"
        case .disconnected: return "Offline"
        }
    }

    var color: Color {
        switch self {
        case .connecting: return .orange
        case .connected: return .green
        case .unauthorized: return .yellow
        case .disconnected: return .red
        }
    }
}

@MainActor
@Observable
final class PfadViewModel {
    static let defaultSpriteURL = "https://pfad-bdfsw.sprites.app"

    var selectedTab: PfadTab = .today
    var spriteURL: String
    var bearerToken: String

    var connectionStatus: ConnectionStatus = .connecting
    var health: HealthResponse?
    var state: PfadState = .empty
    var artifacts: [ArtifactInfo] = []
    var messages: [ChatMessageDTO] = []
    var live: LiveSnapshotDTO = .idle

    var draftMessage: String = ""
    var isSending: Bool = false
    var isTranscribing: Bool = false
    var bannerError: String?

    // Floating Push-to-Talk & Coach Overlay state
    var isChatComposerFocused: Bool = false
    var showCoachOverlay: Bool = false
    var lastSpokenTranscript: String?
    var xpToast: String?

    var showSettingsSheet: Bool = false
    var previewArtifact: ArtifactInfo?
    var previewArtifactContent: String = ""
    var isLoadingArtifact: Bool = false

    let recorder = VoiceRecorder()
    private var sseTask: Task<Void, Never>?
    private var xpToastTask: Task<Void, Never>?
    private var pttPressStartedAt: Date?
    private var pttHandsFreeMode: Bool = false
    private var hasStarted: Bool = false

    init() {
        let savedURL = UserDefaults.standard.string(forKey: "pfad.spriteURL")
        self.spriteURL = (savedURL?.isEmpty == false) ? savedURL! : Self.defaultSpriteURL
        self.bearerToken = KeychainStore.loadToken() ?? ""
    }

    private var api: PfadAPI {
        PfadAPI(baseURLString: spriteURL, token: bearerToken)
    }

    var openrouterRestricted: Bool {
        health?.connectors.openrouter.status == "restricted"
    }

    var deepgramRestricted: Bool {
        health?.connectors.deepgram.status == "restricted"
    }

    var latestAssistantMessage: ChatMessageDTO? {
        messages.last(where: { $0.role == "assistant" })
    }

    var completedTodayCount: Int {
        state.todaySteps.filter { $0.status == "completed" || $0.status == "partial" }.count
    }

    var activeMilestone: MilestoneItem? {
        state.milestones.first(where: { $0.status == "active" }) ?? state.milestones.first
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        reconnect()
    }

    func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            if hasStarted && sseTask == nil {
                reconnect()
            }
        case .background:
            if recorder.isRecording {
                cancelPushToTalk()
            }
            sseTask?.cancel()
            sseTask = nil
        case .inactive:
            break
        @unknown default:
            break
        }
    }

    func saveSettings(url: String, token: String) {
        self.spriteURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        self.bearerToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(self.spriteURL, forKey: "pfad.spriteURL")
        KeychainStore.saveToken(self.bearerToken)
        reconnect()
    }

    func reconnect() {
        sseTask?.cancel()
        connectionStatus = .connecting
        bannerError = nil

        sseTask = Task { [weak self] in
            guard let self else { return }
            await self.refreshHealthAndSnapshot()

            while !Task.isCancelled {
                do {
                    for try await event in self.api.streamEvents() {
                        if Task.isCancelled { break }
                        self.connectionStatus = .connected
                        switch event {
                        case .snapshot(let snap):
                            self.state = snap.state
                            self.artifacts = snap.artifacts
                            self.messages = snap.messages
                            self.live = snap.live
                        case .state(let payload):
                            self.state = payload.state
                            self.artifacts = payload.artifacts
                        case .live(let live):
                            self.live = live
                        case .messages(let payload):
                            self.messages = payload.messages
                        }
                    }
                } catch PfadAPIError.unauthorized {
                    self.connectionStatus = .unauthorized
                    self.bannerError = "Authentication required. Update your Sprites token in Settings."
                    return
                } catch {
                    if Task.isCancelled { return }
                    self.connectionStatus = .disconnected(error.localizedDescription)
                    try? await Task.sleep(for: .seconds(3))
                }
            }
        }
    }

    func refreshHealthAndSnapshot() async {
        do {
            async let healthReq = api.fetchHealth()
            async let stateReq = api.fetchState()
            let (h, s) = try await (healthReq, stateReq)
            self.health = h
            self.state = s.state
            self.artifacts = s.artifacts
            self.messages = s.messages
            self.live = s.live
            self.connectionStatus = .connected
            self.bannerError = nil
        } catch PfadAPIError.unauthorized {
            self.connectionStatus = .unauthorized
            self.bannerError = "Unauthorized. Open Settings to configure your Sprites Bearer token."
        } catch {
            self.connectionStatus = .disconnected(error.localizedDescription)
            self.bannerError = error.localizedDescription
        }
    }

    func sendMessage(_ customText: String? = nil, showOverlay: Bool = true) async {
        let text = (customText ?? draftMessage).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        if customText == nil {
            draftMessage = ""
        }
        if showOverlay && selectedTab != .checkin {
            withAnimation(.spring(duration: 0.35)) {
                showCoachOverlay = true
            }
        }

        isSending = true
        bannerError = nil
        defer { isSending = false }

        do {
            _ = try await api.submitCheckin(message: text)
        } catch {
            bannerError = error.localizedDescription
        }
    }

    func toggleStep(_ step: TodayStepItem, targetStatus: String? = nil, note: String? = nil) async {
        let nextStatus = targetStatus ?? (step.status == "completed" ? "pending" : "completed")
        let previousStatus = step.status
        bannerError = nil
        do {
            let response = try await api.updateStep(stepId: step.id, status: nextStatus, note: note)
            withAnimation(.spring(duration: 0.4)) {
                self.state = response.state
            }
            if nextStatus == "completed" && previousStatus != "completed" {
                Haptics.notify(.success)
                triggerXPToast("+35 XP · Step completed")
            } else if nextStatus == "partial" && previousStatus == "pending" {
                Haptics.impact(.light)
                triggerXPToast("+20 XP · Partial momentum counted")
            } else {
                Haptics.impact(.soft)
            }
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
        }
    }

    private func triggerXPToast(_ message: String) {
        xpToastTask?.cancel()
        withAnimation(.spring(duration: 0.35)) {
            xpToast = message
        }
        xpToastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.8))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                self?.xpToast = nil
            }
        }
    }

    func abortCurrentRun() async {
        Haptics.impact(.medium)
        do {
            try await api.abortRun()
        } catch {
            bannerError = error.localizedDescription
        }
    }

    func resetConversation() async {
        do {
            try await api.resetConversation()
            showCoachOverlay = false
            lastSpokenTranscript = nil
            await refreshHealthAndSnapshot()
        } catch {
            bannerError = error.localizedDescription
        }
    }

    // MARK: - Always-Available Push-to-Talk (Hold to talk, or quick-tap for hands-free)

    func handlePushToTalkPressDown() {
        // If already in hands-free recording mode, tapping again stops and sends.
        if recorder.isRecording && pttHandsFreeMode {
            pttHandsFreeMode = false
            Haptics.impact(.light)
            Task { await finishVoiceAndSend() }
            return
        }

        guard !recorder.isRecording && !isTranscribing else { return }
        pttPressStartedAt = Date()
        pttHandsFreeMode = false
        bannerError = nil
        Haptics.impact(.medium)

        Task {
            let started = await recorder.startRecording()
            if !started, let err = recorder.errorMessage {
                Haptics.notify(.error)
                bannerError = err
                pttPressStartedAt = nil
            }
        }
    }

    func handlePushToTalkRelease() {
        guard let pressStart = pttPressStartedAt else { return }
        let heldFor = Date().timeIntervalSince(pressStart)
        pttPressStartedAt = nil

        // Quick tap (< 0.32s) stays recording in hands-free mode so tapping once to start
        // and tapping again to send works naturally alongside hold-to-talk.
        if heldFor < 0.32 {
            pttHandsFreeMode = true
            return
        }

        Haptics.impact(.light)
        Task { await finishVoiceAndSend() }
    }

    func cancelPushToTalk() {
        pttPressStartedAt = nil
        pttHandsFreeMode = false
        recorder.cancelRecording()
        Haptics.impact(.soft)
    }

    func finishVoiceAndSend() async {
        pttPressStartedAt = nil
        pttHandsFreeMode = false

        guard let capture = recorder.stopRecording(), !capture.data.isEmpty else {
            return
        }

        isTranscribing = true
        bannerError = nil
        if selectedTab != .checkin {
            withAnimation(.spring(duration: 0.35)) {
                showCoachOverlay = true
            }
        }

        defer { isTranscribing = false }

        do {
            let result = try await api.transcribe(audioData: capture.data, contentType: "audio/wav")
            let spoken = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !spoken.isEmpty else {
                bannerError = "Didn't catch any speech—try holding the mic button a moment longer."
                return
            }
            lastSpokenTranscript = spoken
            await sendMessage(spoken, showOverlay: true)
        } catch {
            bannerError = error.localizedDescription
        }
    }

    func openArtifact(_ artifact: ArtifactInfo) async {
        previewArtifact = artifact
        previewArtifactContent = ""
        isLoadingArtifact = true
        defer { isLoadingArtifact = false }

        do {
            previewArtifactContent = try await api.fetchArtifactText(name: artifact.name)
        } catch {
            previewArtifactContent = "Failed to load artifact: \(error.localizedDescription)"
        }
    }

    func openArtifactByName(_ name: String) async {
        if let found = artifacts.first(where: { $0.name == name }) {
            await openArtifact(found)
        } else {
            let placeholder = ArtifactInfo(
                name: name,
                title: name,
                mimeType: "text/markdown",
                sizeBytes: 0,
                updatedAt: ""
            )
            await openArtifact(placeholder)
        }
    }
}
