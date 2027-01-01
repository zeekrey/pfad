import Foundation
import SwiftUI
import UIKit

enum PfadTab: String, CaseIterable, Identifiable {
    case today = "Next"
    case progress = "Path"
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

struct ProviderUnavailableInfo: Identifiable, Equatable, Sendable {
    let id = UUID()
    let title: String
    let message: String
    let manageUrl: String?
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

    // Providers & Models
    var providers: [ProviderInfoDTO] = []
    var isUpdatingProvider: Bool = false
    var providerAlert: ProviderUnavailableInfo?

    // Goal Planner
    var isPlanningGoal: Bool = false
    var showGoalPlannerSheet: Bool = false
    var goalPlanError: ProviderUnavailableInfo?

    // Custom Instructions
    var isSavingInstructions: Bool = false
    var showInstructionsSavedBadge: Bool = false

    // Screenshot & Share Studio
    var shareSheetQuest: QuestTodoItem?
    var recentlyCompletedQuestForToast: QuestTodoItem?
    var screenshotImages: [String: UIImage] = [:]
    var loadingScreenshots: Set<String> = []
    var isUploadingScreenshot: Bool = false
    var screenshotUploadWarning: String?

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

    private enum PTTPendingAction {
        case cancel
        case finishOnStart
    }

    let recorder = VoiceRecorder()
    private var sseTask: Task<Void, Never>?
    private var xpToastTask: Task<Void, Never>?
    private var instructionsBadgeTask: Task<Void, Never>?
    private var pttPressStartedAt: Date?
    private var pttHandsFreeMode: Bool = false
    private var pttIsStarting: Bool = false
    private var pttPendingAction: PTTPendingAction?
    private var pttSessionID: UInt64 = 0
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

    var hasRestrictedConnectors: Bool {
        health?.connectors.allConnectors.contains(where: { $0.status == "restricted" }) == true
    }

    var latestAssistantMessage: ChatMessageDTO? {
        messages.last(where: { $0.role == "assistant" })
    }

    // MARK: - Timeless Quest Progression

    var effectiveQuests: [QuestTodoItem] {
        state.effectiveQuests
    }

    var pendingQuests: [QuestTodoItem] {
        effectiveQuests.filter { !$0.isCompleted }
    }

    var nextUpQuests: [QuestTodoItem] {
        Array(pendingQuests.prefix(3))
    }

    var accomplishedQuests: [QuestTodoItem] {
        effectiveQuests.filter { $0.isCompleted }
    }

    var completedQuestCount: Int {
        accomplishedQuests.count
    }

    var remainingQuestCount: Int {
        pendingQuests.count
    }

    var questCompletionPercent: Int {
        let total = effectiveQuests.count
        guard total > 0 else { return 0 }
        return Int((Double(completedQuestCount) / Double(total) * 100.0).rounded())
    }

    var hasCustomInstructions: Bool {
        !state.customInstructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var activeMilestone: MilestoneItem? {
        state.milestones.first(where: { $0.status == "active" }) ?? state.milestones.first
    }

    func milestone(for id: String?) -> MilestoneItem? {
        guard let id, !id.isEmpty else { return nil }
        return state.milestones.first(where: { $0.id == id })
    }

    // MARK: - Providers & Models

    var selectedProviderId: String {
        state.settings?.selectedProvider ?? health?.provider ?? "openrouter"
    }

    var effectiveProviders: [ProviderInfoDTO] {
        if !providers.isEmpty {
            return providers
        }
        if let hp = health?.providers, !hp.isEmpty {
            return hp
        }
        // Fallback representation from health connectors or defaults so the UI always lists all 3 choices.
        let orConn = health?.connectors.openrouter
        let antConn = health?.connectors.anthropic
        let oaiConn = health?.connectors.openai
        return [
            ProviderInfoDTO(
                id: "openrouter",
                name: "OpenRouter",
                available: orConn?.status == "connected",
                status: orConn?.status ?? "not_configured",
                plannerModel: "openai/gpt-6.2-sol",
                agentModel: "openai/gpt-6-luna",
                reason: orConn?.reason,
                manageUrl: orConn?.manageUrl
            ),
            ProviderInfoDTO(
                id: "anthropic",
                name: "Anthropic (Claude)",
                available: antConn?.status == "connected",
                status: antConn?.status ?? "unconfigured",
                plannerModel: "claude-opus-5-6",
                agentModel: "claude-haiku-5-5",
                reason: antConn?.reason ?? "Configure the Anthropic connector in Fly.io to enable Claude models.",
                manageUrl: antConn?.manageUrl
            ),
            ProviderInfoDTO(
                id: "openai",
                name: "OpenAI (GPT)",
                available: oaiConn?.status == "connected",
                status: oaiConn?.status ?? "not_configured",
                plannerModel: "gpt-6.2-sol",
                agentModel: "gpt-6-luna",
                reason: oaiConn?.reason ?? "Configure the OpenAI connector in Fly.io to enable GPT models.",
                manageUrl: oaiConn?.manageUrl
            )
        ]
    }

    var currentProvider: ProviderInfoDTO? {
        effectiveProviders.first(where: { $0.id == selectedProviderId })
    }

    var activePlannerModel: String {
        if let model = state.settings?.plannerModel, !model.isEmpty {
            return model
        }
        if let model = health?.plannerModel, !model.isEmpty {
            return model
        }
        if let model = currentProvider?.plannerModel, !model.isEmpty {
            return model
        }
        return PfadSettingsState.default.plannerModel
    }

    var activeAgentModel: String {
        if let model = state.settings?.agentModel, !model.isEmpty {
            return model
        }
        if let model = health?.agentModel, !model.isEmpty {
            return model
        }
        if let model = health?.model, !model.isEmpty {
            return model
        }
        if let model = currentProvider?.agentModel, !model.isEmpty {
            return model
        }
        return PfadSettingsState.default.agentModel
    }

    // MARK: - Lifecycle & SSE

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
                            if let p = snap.providers, !p.isEmpty {
                                self.providers = p
                            }
                            self.syncShareSheetQuestIfNeeded()
                        case .state(let payload):
                            self.state = payload.state
                            self.artifacts = payload.artifacts
                            self.syncShareSheetQuestIfNeeded()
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
            async let providersReq = try? api.fetchProviders()
            let (h, s, p) = try await (healthReq, stateReq, providersReq)
            self.health = h
            self.state = s.state
            self.artifacts = s.artifacts
            self.messages = s.messages
            self.live = s.live
            if let list = p?.providers, !list.isEmpty {
                self.providers = list
            } else if let list = s.providers, !list.isEmpty {
                self.providers = list
            } else if let list = h.providers, !list.isEmpty {
                self.providers = list
            }
            self.connectionStatus = .connected
            self.bannerError = nil
            self.syncShareSheetQuestIfNeeded()
        } catch PfadAPIError.unauthorized {
            self.connectionStatus = .unauthorized
            self.bannerError = "Unauthorized. Open Settings to configure your Sprites Bearer token."
        } catch {
            self.connectionStatus = .disconnected(error.localizedDescription)
            self.bannerError = error.localizedDescription
        }
    }

    private func syncShareSheetQuestIfNeeded() {
        guard let current = shareSheetQuest else { return }
        if let updated = effectiveQuests.first(where: { $0.id == current.id }) {
            shareSheetQuest = updated
        }
    }

    // MARK: - Feature 1: Model Provider Selection

    func selectProvider(_ provider: ProviderInfoDTO) async {
        if !provider.available {
            Haptics.notify(.warning)
            let reason = provider.reason?.isEmpty == false
                ? provider.reason!
                : "\(provider.name) is not currently available. Configure its connector in Fly.io to enable it."
            providerAlert = ProviderUnavailableInfo(
                title: "\(provider.name) Unavailable",
                message: reason,
                manageUrl: provider.manageUrl
            )
            return
        }

        isUpdatingProvider = true
        providerAlert = nil
        defer { isUpdatingProvider = false }

        do {
            let response = try await api.selectProvider(provider.id)
            withAnimation(.spring(duration: 0.3)) {
                self.state = response.state
                if let updatedProviders = response.providers, !updatedProviders.isEmpty {
                    self.providers = updatedProviders
                }
            }
            Haptics.notify(.success)
            Task { await refreshHealthAndSnapshot() }
        } catch PfadAPIError.providerNotConfigured(let message, _, let manageUrl) {
            Haptics.notify(.error)
            providerAlert = ProviderUnavailableInfo(
                title: "\(provider.name) Not Configured",
                message: message.isEmpty
                    ? "Configure \(provider.name) in Fly.io to use this provider."
                    : message,
                manageUrl: manageUrl ?? provider.manageUrl
            )
        } catch {
            Haptics.notify(.error)
            providerAlert = ProviderUnavailableInfo(
                title: "Couldn't Switch Provider",
                message: error.localizedDescription,
                manageUrl: provider.manageUrl
            )
        }
    }

    // MARK: - Feature 3: Custom Instructions

    @discardableResult
    func saveCustomInstructions(_ text: String) async -> Bool {
        isSavingInstructions = true
        bannerError = nil
        defer { isSavingInstructions = false }

        do {
            let response = try await api.updateCustomInstructions(text)
            withAnimation(.spring(duration: 0.3)) {
                self.state = response.state
            }
            Haptics.notify(.success)
            triggerInstructionsSavedBadge()
            return true
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
            return false
        }
    }

    private func triggerInstructionsSavedBadge() {
        instructionsBadgeTask?.cancel()
        withAnimation(.spring(duration: 0.28)) {
            showInstructionsSavedBadge = true
        }
        instructionsBadgeTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self?.showInstructionsSavedBadge = false
            }
        }
    }

    // MARK: - Feature 2: Goal Planner & Editable Quest Plan

    @discardableResult
    func generateGoalPlan(
        title: String,
        description: String?,
        additionalContext: String?
    ) async -> Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return false }

        isPlanningGoal = true
        goalPlanError = nil
        bannerError = nil
        defer { isPlanningGoal = false }

        do {
            let response = try await api.createGoalPlan(
                goalTitle: trimmedTitle,
                goalDescription: description?.trimmingCharacters(in: .whitespacesAndNewlines),
                additionalContext: additionalContext?.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            withAnimation(.spring(duration: 0.45)) {
                self.state = response.state
            }
            Haptics.notify(.success)
            showGoalPlannerSheet = false
            triggerXPToast("Quest plan ready · \(response.state.effectiveQuests.count) quests", completedQuest: nil)
            return true
        } catch PfadAPIError.providerNotConfigured(let message, _, let manageUrl) {
            Haptics.notify(.error)
            let info = ProviderUnavailableInfo(
                title: "Provider Not Configured in Fly.io",
                message: message.isEmpty
                    ? "The active model provider needs to be configured in Fly.io before generating a quest plan."
                    : message,
                manageUrl: manageUrl ?? currentProvider?.manageUrl
            )
            goalPlanError = info
            bannerError = info.message
            return false
        } catch {
            Haptics.notify(.error)
            goalPlanError = ProviderUnavailableInfo(
                title: "Couldn't Create Quest Plan",
                message: error.localizedDescription,
                manageUrl: currentProvider?.manageUrl
            )
            bannerError = error.localizedDescription
            return false
        }
    }

    func toggleQuest(_ quest: QuestTodoItem, targetStatus: String? = nil, note: String? = nil) async {
        let nextStatus = targetStatus ?? (quest.isCompleted ? "pending" : "completed")
        let previousStatus = quest.status
        bannerError = nil
        do {
            let response = try await api.updateStep(stepId: quest.id, status: nextStatus, note: note)
            withAnimation(.spring(duration: 0.4)) {
                self.state = response.state
            }
            self.syncShareSheetQuestIfNeeded()

            if nextStatus == "completed" && previousStatus != "completed" {
                Haptics.notify(.success)
                let updatedQuest = response.state.effectiveQuests.first(where: { $0.id == quest.id }) ?? quest
                triggerXPToast("+35 XP · Quest accomplished", completedQuest: updatedQuest)
            } else if nextStatus == "partial" && previousStatus == "pending" {
                Haptics.impact(.light)
                triggerXPToast("+20 XP · Partial momentum logged", completedQuest: nil)
            } else {
                Haptics.impact(.soft)
            }
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
        }
    }

    @discardableResult
    func addQuest(
        title: String,
        description: String,
        difficulty: String,
        milestoneId: String?
    ) async -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        bannerError = nil

        do {
            let response = try await api.addQuest(
                title: trimmed,
                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                difficulty: difficulty,
                milestoneId: milestoneId
            )
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
            }
            Haptics.notify(.success)
            return true
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
            return false
        }
    }

    @discardableResult
    func updateQuest(
        id: String,
        title: String,
        description: String,
        difficulty: String,
        status: String,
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
                milestoneId: milestoneId,
                clearMilestone: milestoneId == nil
            )
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
            }
            self.syncShareSheetQuestIfNeeded()
            Haptics.notify(.success)
            return true
        } catch {
            Haptics.notify(.error)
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
            }
            Haptics.impact(.light)
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
        }
    }

    func moveQuest(_ quest: QuestTodoItem, offset: Int) async {
        var list = effectiveQuests
        guard let currentIndex = list.firstIndex(where: { $0.id == quest.id }) else { return }
        let targetIndex = currentIndex + offset
        guard targetIndex >= 0 && targetIndex < list.count else { return }

        list.swapAt(currentIndex, targetIndex)
        await saveReorderedQuests(list)
    }

    func reorderQuests(from source: IndexSet, to destination: Int) async {
        var list = effectiveQuests
        list.move(fromOffsets: source, toOffset: destination)
        await saveReorderedQuests(list)
    }

    private func saveReorderedQuests(_ ordered: [QuestTodoItem]) async {
        let renumbered = ordered.enumerated().map { idx, item -> QuestTodoItem in
            var copy = item
            copy.order = idx
            return copy
        }
        // Optimistic update
        withAnimation(.spring(duration: 0.3)) {
            self.state.quests = renumbered
        }
        Haptics.impact(.light)

        do {
            let response = try await api.replaceQuests(renumbered)
            withAnimation(.spring(duration: 0.3)) {
                self.state = response.state
            }
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
            await refreshHealthAndSnapshot()
        }
    }

    // MARK: - Feature 4: Screenshots (Box Storage) & Shareable Cards

    func openShareStudio(for quest: QuestTodoItem) {
        Haptics.impact(.light)
        screenshotUploadWarning = nil
        shareSheetQuest = quest
        if let filename = quest.screenshot?.filename, !filename.isEmpty {
            Task { await loadScreenshotIfNeeded(filename: filename) }
        }
    }

    func loadScreenshotIfNeeded(filename: String) async {
        guard !filename.isEmpty else { return }
        guard screenshotImages[filename] == nil, !loadingScreenshots.contains(filename) else { return }

        loadingScreenshots.insert(filename)
        defer { loadingScreenshots.remove(filename) }

        do {
            let data = try await api.fetchScreenshotData(filename: filename)
            if let image = UIImage(data: data) {
                screenshotImages[filename] = image
            }
        } catch {
            // Silent fail for thumbnail fetches; user can retry in sheet.
        }
    }

    @discardableResult
    func uploadScreenshot(
        for quest: QuestTodoItem,
        image: UIImage,
        caption: String?
    ) async -> ScreenshotUploadResponse? {
        isUploadingScreenshot = true
        screenshotUploadWarning = nil
        bannerError = nil
        defer { isUploadingScreenshot = false }

        let resized = resizeImageIfNeeded(image, maxDimension: 1600)
        guard let jpegData = resized.jpegData(compressionQuality: 0.84) else {
            bannerError = "Couldn't encode screenshot image."
            Haptics.notify(.error)
            return nil
        }

        let base64 = jpegData.base64EncodedString()
        let filename = "quest-\(quest.id)-\(Int(Date().timeIntervalSince1970)).jpg"
        let trimmedCaption = caption?.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let response = try await api.uploadQuestScreenshot(
                questId: quest.id,
                imageBase64: base64,
                mimeType: "image/jpeg",
                filename: filename,
                caption: (trimmedCaption?.isEmpty == false) ? trimmedCaption : nil
            )
            withAnimation(.spring(duration: 0.35)) {
                self.state = response.state
            }
            self.screenshotImages[response.screenshot.filename] = resized
            if let updated = response.state.effectiveQuests.first(where: { $0.id == quest.id }) {
                if self.shareSheetQuest?.id == quest.id {
                    self.shareSheetQuest = updated
                }
            }
            if !response.boxUploaded {
                self.screenshotUploadWarning = response.boxWarning
            }
            Haptics.notify(.success)
            return response
        } catch {
            Haptics.notify(.error)
            bannerError = error.localizedDescription
            return nil
        }
    }

    private func resizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let newSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: - Coaching Chat & Voice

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

    private func triggerXPToast(_ message: String, completedQuest: QuestTodoItem?) {
        xpToastTask?.cancel()
        withAnimation(.spring(duration: 0.35)) {
            xpToast = message
            recentlyCompletedQuestForToast = completedQuest
        }
        let duration: Double = completedQuest != nil ? 6.0 : 2.8
        xpToastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                self?.xpToast = nil
                self?.recentlyCompletedQuestForToast = nil
            }
        }
    }

    func dismissXPToast() {
        xpToastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            xpToast = nil
            recentlyCompletedQuestForToast = nil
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
        if recorder.isRecording && pttHandsFreeMode {
            pttHandsFreeMode = false
            pttPressStartedAt = nil
            Haptics.impact(.light)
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
        Haptics.impact(.medium)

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
                    Haptics.notify(.error)
                    bannerError = err
                }
                pttPressStartedAt = nil
                pttHandsFreeMode = false
                pttPendingAction = nil
                return
            }

            if pttPendingAction == .finishOnStart {
                pttPendingAction = nil
                Haptics.impact(.light)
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

        Haptics.impact(.light)
        Task { await finishVoiceAndSend() }
    }

    func cancelPushToTalk() {
        pttSessionID &+= 1
        pttPressStartedAt = nil
        pttHandsFreeMode = false
        pttIsStarting = false
        pttPendingAction = .cancel
        recorder.cancelRecording()
        Haptics.impact(.soft)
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
