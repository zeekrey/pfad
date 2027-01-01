import AppKit
import Foundation
import SwiftUI

enum PfadTab: String, CaseIterable, Identifiable {
    case today = "Next Up"
    case progress = "Quest Plan"
    case checkin = "Coach"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .today: return "sparkles"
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
    static let defaultSpriteURL: String = {
        if let envURL = ProcessInfo.processInfo.environment["PFAD_SPRITE_URL"]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !envURL.isEmpty {
            return envURL
        }
        return "https://your-sprite.sprites.app"
    }()

    var selectedTab: PfadTab = .today
    var spriteURL: String
    var bearerToken: String

    var connectionStatus: ConnectionStatus = .connecting
    var health: HealthResponse?
    var state: PfadState = .empty
    var artifacts: [ArtifactInfo] = []
    var messages: [ChatMessageDTO] = []
    var live: LiveSnapshotDTO = .idle

    // Feature 1: Model Providers
    var providers: [ProviderInfoDTO] = []
    var isUpdatingProvider: Bool = false
    var providerError: ProviderConfigError?
    var providerSuccessMessage: String?

    // Feature 2: Foundation Model Goal Planning & Editable Quests
    var isGeneratingPlan: Bool = false
    var planError: ProviderConfigError?
    var showNewGoalSheet: Bool = false
    var showCreateQuestSheet: Bool = false
    var editingQuest: QuestTodoItem?
    var recentlyCompletedQuest: QuestTodoItem?

    // Feature 3: Custom Instructions
    var isSavingInstructions: Bool = false
    var instructionsSavedAt: Date?
    var showInstructionsSheet: Bool = false

    // Feature 4: Screenshots (Box / Sprite) & Shareable Card Studio
    var screenshotImages: [String: NSImage] = [:]
    var loadingScreenshots: Set<String> = []
    var isUploadingScreenshot: Bool = false
    var lastBoxUploadInfo: (boxUploaded: Bool, boxWarning: String?)?
    var shareQuest: QuestTodoItem?

    // Coach / Voice
    var draftMessage: String = ""
    var isSending: Bool = false
    var isTranscribing: Bool = false
    var bannerError: String?

    // Floating Push-to-Talk & Coach Overlay state
    var showQuickTextInput: Bool = false
    var showCoachOverlay: Bool = false
    var lastSpokenTranscript: String?
    var xpToast: String?
    var xpToastQuest: QuestTodoItem?

    // Settings & Artifacts
    var showSettingsSheet: Bool = false
    var previewArtifact: ArtifactInfo?
    var previewArtifactContent: String = ""
    var isLoadingArtifact: Bool = false

    private enum PTTPendingAction {
        case cancel
        case finishOnStart
    }

    let recorder = VoiceRecorder()
    private var sseTask: Task<Void, Never>?
    private var xpToastTask: Task<Void, Never>?
    private var providerSuccessTask: Task<Void, Never>?
    private var pttPressStartedAt: Date?
    private var pttHandsFreeMode: Bool = false
    private var pttIsStarting: Bool = false
    private var pttPendingAction: PTTPendingAction?
    private var pttSessionID: UInt64 = 0

    init() {
        let savedURL = UserDefaults.standard.string(forKey: "pfad.spriteURL")
        self.spriteURL = (savedURL?.isEmpty == false) ? savedURL! : Self.defaultSpriteURL
        self.bearerToken = KeychainStore.loadToken() ?? ""
    }

    private var api: PfadAPI {
        PfadAPI(baseURLString: spriteURL, token: bearerToken)
    }

    // MARK: - Provider Computed Properties

    static let fallbackProviders: [ProviderInfoDTO] = [
        ProviderInfoDTO(
            id: "openrouter",
            name: "OpenRouter",
            available: true,
            status: "connected",
            plannerModel: "openai/gpt-6.2-sol",
            agentModel: "openai/gpt-6-luna",
            reason: nil,
            manageUrl: nil
        ),
        ProviderInfoDTO(
            id: "anthropic",
            name: "Anthropic (Claude)",
            available: false,
            status: "unconfigured",
            plannerModel: "claude-opus-5-6",
            agentModel: "claude-haiku-5-5",
            reason: "Configure the Anthropic connector in Fly.io to enable Claude models.",
            manageUrl: "https://sprites.dev"
        ),
        ProviderInfoDTO(
            id: "openai",
            name: "OpenAI (GPT)",
            available: false,
            status: "unconfigured",
            plannerModel: "gpt-6.2-sol",
            agentModel: "gpt-6-luna",
            reason: "Configure the OpenAI connector in Fly.io to enable direct GPT models.",
            manageUrl: "https://sprites.dev"
        )
    ]

    var effectiveProviders: [ProviderInfoDTO] {
        if !providers.isEmpty { return providers }
        if let hp = health?.providers, !hp.isEmpty { return hp }
        return Self.fallbackProviders
    }

    var selectedProviderId: String {
        state.settings?.selectedProvider
            ?? health?.provider
            ?? "openrouter"
    }

    var activeProviderInfo: ProviderInfoDTO? {
        effectiveProviders.first(where: { $0.id == selectedProviderId })
    }

    var activeProviderName: String {
        if let info = activeProviderInfo { return info.name }
        switch selectedProviderId.lowercased() {
        case "anthropic": return "Anthropic (Claude)"
        case "openai": return "OpenAI (GPT)"
        default: return "OpenRouter"
        }
    }

    var activePlannerModel: String {
        state.settings?.plannerModel
            ?? health?.plannerModel
            ?? activeProviderInfo?.plannerModel
            ?? "openai/gpt-6.2-sol"
    }

    var activeAgentModel: String {
        state.settings?.agentModel
            ?? health?.agentModel
            ?? health?.model
            ?? activeProviderInfo?.agentModel
            ?? "openai/gpt-6-luna"
    }

    // MARK: - Connector & Instructions Computed Properties

    var openrouterRestricted: Bool {
        health?.connectors.openrouter.status == "restricted"
    }

    var deepgramRestricted: Bool {
        health?.connectors.deepgram.status == "restricted"
    }

    var hasCustomInstructions: Bool {
        !state.customInstructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var latestAssistantMessage: ChatMessageDTO? {
        messages.last(where: { $0.role == "assistant" })
    }

    // MARK: - Timeless Quests Computed Properties

    var effectiveQuests: [QuestTodoItem] {
        state.effectiveQuests
    }

    var pendingQuests: [QuestTodoItem] {
        effectiveQuests.filter { $0.status != "completed" }
    }

    /// The next 1–3 focused quests surfaced on the Next Up view.
    var nextUpQuests: [QuestTodoItem] {
        Array(pendingQuests.prefix(3))
    }

    var completedQuests: [QuestTodoItem] {
        effectiveQuests.filter { $0.status == "completed" }
    }

    var partialQuests: [QuestTodoItem] {
        effectiveQuests.filter { $0.status == "partial" }
    }

    var completedQuestsCount: Int {
        completedQuests.count
    }

    var pendingQuestsCount: Int {
        pendingQuests.count
    }

    var partialQuestsCount: Int {
        max(partialQuests.count, state.momentum.partialSteps)
    }

    var totalQuestsCount: Int {
        effectiveQuests.count
    }

    var completionFraction: Double {
        guard totalQuestsCount > 0 else { return 0 }
        return Double(completedQuestsCount) / Double(totalQuestsCount)
    }

    var completionPercent: Int {
        Int((completionFraction * 100).rounded())
    }

    var activeMilestone: MilestoneItem? {
        state.milestones.first(where: { $0.status == "active" }) ?? state.milestones.first
    }

    func milestone(for milestoneId: String?) -> MilestoneItem? {
        guard let milestoneId, !milestoneId.isEmpty else { return nil }
        return state.milestones.first(where: { $0.id == milestoneId })
    }

    /// Keeps `shareQuest` synchronized with the latest server `PfadState` (e.g. after screenshot upload).
    func latestQuest(for quest: QuestTodoItem) -> QuestTodoItem {
        effectiveQuests.first(where: { $0.id == quest.id }) ?? quest
    }

    // MARK: - Connection Lifecycle

    func start() {
        reconnect()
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
                            if let p = snap.providers, !p.isEmpty {
                                self.providers = p
                            }
                            self.syncShareQuest()
                        case .state(let payload):
                            self.state = payload.state
                            self.artifacts = payload.artifacts
                            self.syncShareQuest()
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
            if let p = s.providers, !p.isEmpty {
                self.providers = p
            } else if let hp = h.providers, !hp.isEmpty {
                self.providers = hp
            }
            self.connectionStatus = .connected
            self.bannerError = nil
            self.syncShareQuest()

            // Resiliently fetch /providers in case health/snapshot didn't include the full list.
            if let providersResp = try? await api.fetchProviders(), !providersResp.providers.isEmpty {
                self.providers = providersResp.providers
            }
        } catch PfadAPIError.unauthorized {
            self.connectionStatus = .unauthorized
            self.bannerError = "Unauthorized. Open Settings to configure your Sprites Bearer token."
        } catch {
            self.connectionStatus = .disconnected(error.localizedDescription)
            self.bannerError = error.localizedDescription
        }
    }

    private func syncShareQuest() {
        if let current = shareQuest, let updated = effectiveQuests.first(where: { $0.id == current.id }) {
            shareQuest = updated
        }
        if let recent = recentlyCompletedQuest, let updated = effectiveQuests.first(where: { $0.id == recent.id }) {
            recentlyCompletedQuest = updated
        }
    }

    // MARK: - Feature 1: Model Provider Selection

    func selectProvider(_ provider: ProviderInfoDTO) async {
        providerError = nil
        providerSuccessMessage = nil

        if !provider.available {
            providerError = ProviderConfigError(
                message: provider.reason
                    ?? "\(provider.name) is not configured on your Fly.io Sprite yet. Configure its connector in Fly.io—API keys are never stored in this app.",
                provider: provider.name,
                manageUrl: provider.manageUrl
            )
            return
        }

        isUpdatingProvider = true
        defer { isUpdatingProvider = false }

        do {
            let response = try await api.setProvider(provider.id)
            withAnimation(.spring(duration: 0.3)) {
                self.state = response.state
                if let updatedProviders = response.providers, !updatedProviders.isEmpty {
                    self.providers = updatedProviders
                }
            }
            showProviderSuccess("Switched to \(provider.name)")
            Task { await self.refreshHealthAndSnapshot() }
        } catch PfadAPIError.providerNotConfigured(let message, let providerName, let manageUrl) {
            providerError = ProviderConfigError(
                message: message,
                provider: providerName ?? provider.name,
                manageUrl: manageUrl ?? provider.manageUrl
            )
        } catch {
            providerError = ProviderConfigError(
                message: error.localizedDescription,
                provider: provider.name,
                manageUrl: provider.manageUrl
            )
        }
    }

    private func showProviderSuccess(_ message: String) {
        providerSuccessTask?.cancel()
        withAnimation(.spring(duration: 0.3)) {
            providerSuccessMessage = message
        }
        providerSuccessTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self?.providerSuccessMessage = nil
            }
        }
    }

    // MARK: - Feature 2: Goal Planning & Editable Quest CRUD

    func generateGoalPlan(
        goalTitle: String,
        goalDescription: String,
        additionalContext: String
    ) async -> Bool {
        let trimmedTitle = goalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return false }

        isGeneratingPlan = true
        planError = nil
        bannerError = nil
        defer { isGeneratingPlan = false }

        do {
            let response = try await api.generateGoalPlan(
                goalTitle: trimmedTitle,
                goalDescription: goalDescription,
                additionalContext: additionalContext
            )
            withAnimation(.spring(duration: 0.45)) {
                self.state = response.state
                self.recentlyCompletedQuest = nil
                self.showNewGoalSheet = false
            }
            let modelLabel = response.plannerModel ?? activePlannerModel
            triggerXPToast("Quest plan ready · designed by \(modelLabel)", quest: nil)
            return true
        } catch PfadAPIError.providerNotConfigured(let message, let providerName, let manageUrl) {
            planError = ProviderConfigError(
                message: message,
                provider: providerName ?? activeProviderName,
                manageUrl: manageUrl ?? activeProviderInfo?.manageUrl
            )
            return false
        } catch {
            planError = ProviderConfigError(
                message: error.localizedDescription,
                provider: activeProviderName,
                manageUrl: activeProviderInfo?.manageUrl
            )
            return false
        }
    }

    func completeQuest(
        _ quest: QuestTodoItem,
        targetStatus: String? = nil,
        note: String? = nil
    ) async {
        let nextStatus = targetStatus ?? (quest.status == "completed" ? "pending" : "completed")
        let previousStatus = quest.status
        bannerError = nil

        do {
            let response = try await api.updateStep(stepId: quest.id, status: nextStatus, note: note)
            withAnimation(.spring(duration: 0.4)) {
                self.state = response.state
            }
            syncShareQuest()

            if nextStatus == "completed" && previousStatus != "completed" {
                let updated = effectiveQuests.first(where: { $0.id == quest.id }) ?? quest
                withAnimation(.spring(duration: 0.35)) {
                    recentlyCompletedQuest = updated
                }
                triggerXPToast("+35 XP · Quest accomplished!", quest: updated)
            } else if nextStatus == "partial" && previousStatus == "pending" {
                triggerXPToast("+20 XP · Partial momentum counted", quest: nil)
            } else if nextStatus == "pending" && recentlyCompletedQuest?.id == quest.id {
                withAnimation(.easeOut(duration: 0.25)) {
                    recentlyCompletedQuest = nil
                }
            }
        } catch {
            bannerError = error.localizedDescription
        }
    }

    func createQuest(
        title: String,
        description: String,
        difficulty: String,
        milestoneId: String?
    ) async -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        bannerError = nil

        do {
            let response = try await api.createQuest(
                title: trimmed,
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                difficulty: difficulty,
                milestoneId: milestoneId
            )
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
            }
            return true
        } catch {
            bannerError = error.localizedDescription
            return false
        }
    }

    func updateQuest(
        id: String,
        title: String,
        description: String,
        difficulty: String,
        status: String,
        partialNote: String?,
        milestoneId: String?
    ) async -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        bannerError = nil

        do {
            let response = try await api.updateQuest(
                id: id,
                title: trimmed,
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                difficulty: difficulty,
                status: status,
                partialNote: partialNote,
                milestoneId: milestoneId,
                clearMilestone: milestoneId == nil
            )
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
            }
            syncShareQuest()
            return true
        } catch {
            bannerError = error.localizedDescription
            return false
        }
    }

    func deleteQuest(_ quest: QuestTodoItem) async {
        bannerError = nil
        do {
            let response = try await api.deleteQuest(id: quest.id)
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
                if recentlyCompletedQuest?.id == quest.id {
                    recentlyCompletedQuest = nil
                }
                if shareQuest?.id == quest.id {
                    shareQuest = nil
                }
            }
        } catch {
            bannerError = error.localizedDescription
        }
    }

    func moveQuest(id: String, direction: Int) async {
        var list = effectiveQuests
        guard let index = list.firstIndex(where: { $0.id == id }) else { return }
        let destination = index + direction
        guard list.indices.contains(destination) else { return }
        let item = list.remove(at: index)
        list.insert(item, at: destination)
        await persistReorderedQuests(list)
    }

    func reorderQuest(draggedId: String, targetId: String) async {
        guard draggedId != targetId else { return }
        var list = effectiveQuests
        guard let fromIdx = list.firstIndex(where: { $0.id == draggedId }),
              let toIdx = list.firstIndex(where: { $0.id == targetId }) else {
            return
        }
        let item = list.remove(at: fromIdx)
        list.insert(item, at: toIdx)
        await persistReorderedQuests(list)
    }

    private func persistReorderedQuests(_ ordered: [QuestTodoItem]) async {
        let renumbered = ordered.enumerated().map { idx, q -> QuestTodoItem in
            var copy = q
            copy.order = idx
            return copy
        }
        // Optimistic update for snappy UI
        withAnimation(.spring(duration: 0.3)) {
            self.state.quests = renumbered
        }
        bannerError = nil
        do {
            let response = try await api.replaceQuests(renumbered)
            withAnimation(.spring(duration: 0.3)) {
                self.state = response.state
            }
        } catch {
            bannerError = error.localizedDescription
            await refreshHealthAndSnapshot()
        }
    }

    // MARK: - Feature 3: Custom Instructions

    func saveCustomInstructions(_ instructions: String) async -> Bool {
        isSavingInstructions = true
        bannerError = nil
        defer { isSavingInstructions = false }

        do {
            let response = try await api.saveCustomInstructions(instructions)
            withAnimation(.spring(duration: 0.3)) {
                self.state = response.state
                self.instructionsSavedAt = Date()
            }
            return true
        } catch {
            bannerError = error.localizedDescription
            return false
        }
    }

    // MARK: - Feature 4: Screenshots (Box / Sprite) & Shareable Card Studio

    func openShareStudio(for quest: QuestTodoItem) {
        let latest = latestQuest(for: quest)
        lastBoxUploadInfo = nil
        shareQuest = latest
        if let filename = latest.screenshot?.filename, !filename.isEmpty {
            Task { await loadScreenshot(filename: filename) }
        }
    }

    func loadScreenshot(filename: String) async {
        guard !filename.isEmpty else { return }
        if screenshotImages[filename] != nil || loadingScreenshots.contains(filename) {
            return
        }
        loadingScreenshots.insert(filename)
        defer { loadingScreenshots.remove(filename) }

        do {
            let data = try await api.fetchScreenshotData(filename: filename)
            if let image = NSImage(data: data) {
                screenshotImages[filename] = image
            }
        } catch {
            // Silently ignore missing/offline image fetch so thumbnails never spam error banners
        }
    }

    func uploadScreenshot(
        questId: String,
        imageData: Data,
        mimeType: String,
        filename: String?,
        caption: String?
    ) async -> ScreenshotUploadResponse? {
        isUploadingScreenshot = true
        bannerError = nil
        defer { isUploadingScreenshot = false }

        do {
            let base64 = imageData.base64EncodedString()
            let response = try await api.uploadQuestScreenshot(
                questId: questId,
                imageBase64: base64,
                mimeType: mimeType,
                filename: filename,
                caption: caption
            )
            if let image = NSImage(data: imageData) {
                screenshotImages[response.screenshot.filename] = image
            }
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
                self.lastBoxUploadInfo = (response.boxUploaded, response.boxWarning)
            }
            syncShareQuest()
            return response
        } catch {
            bannerError = "Screenshot upload failed: \(error.localizedDescription)"
            return nil
        }
    }

    // MARK: - Coach Messaging & Voice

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

    private func triggerXPToast(_ message: String, quest: QuestTodoItem?) {
        xpToastTask?.cancel()
        withAnimation(.spring(duration: 0.35)) {
            xpToast = message
            xpToastQuest = quest
        }
        xpToastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(quest == nil ? 3.0 : 6.0))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                self?.xpToast = nil
                self?.xpToastQuest = nil
            }
        }
    }

    func abortCurrentRun() async {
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

    // MARK: - Always-Available Push-to-Talk (Hold to talk, or quick-click for hands-free)

    func handlePushToTalkPressDown() {
        if recorder.isRecording && pttHandsFreeMode {
            pttHandsFreeMode = false
            pttPressStartedAt = nil
            Task { await finishVoiceAndSend() }
            return
        }

        guard !recorder.isRecording && !pttIsStarting && !isTranscribing else { return }
        pttSessionID &+= 1
        let sessionID = pttSessionID
        pttIsStarting = true
        pttPendingAction = nil
        pttPressStartedAt = Date()
        pttHandsFreeMode = false
        bannerError = nil

        Task {
            let started = await recorder.startRecording()
            guard sessionID == pttSessionID else {
                if started { recorder.cancelRecording() }
                return
            }
            pttIsStarting = false

            if pttPendingAction == .cancel {
                pttPendingAction = nil
                if started { recorder.cancelRecording() }
                return
            }

            if !started {
                if let err = recorder.errorMessage {
                    bannerError = err
                }
                pttPressStartedAt = nil
                pttHandsFreeMode = false
                pttPendingAction = nil
                return
            }

            if pttPendingAction == .finishOnStart {
                pttPendingAction = nil
                await finishVoiceAndSend()
            }
        }
    }

    func handlePushToTalkRelease() {
        guard let pressStart = pttPressStartedAt else { return }
        let heldFor = Date().timeIntervalSince(pressStart)
        pttPressStartedAt = nil

        if heldFor < 0.32 {
            pttHandsFreeMode = true
            return
        }

        if pttIsStarting {
            pttPendingAction = .finishOnStart
            return
        }

        Task { await finishVoiceAndSend() }
    }

    func cancelPushToTalk() {
        pttSessionID &+= 1
        pttPressStartedAt = nil
        pttHandsFreeMode = false
        pttIsStarting = false
        pttPendingAction = .cancel
        recorder.cancelRecording()
    }

    func finishVoiceAndSend() async {
        pttPressStartedAt = nil
        pttHandsFreeMode = false
        pttPendingAction = nil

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

    // MARK: - Artifacts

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
