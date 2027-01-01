import Foundation

struct GoalState: Codable, Equatable, Sendable {
    var title: String
    var description: String
    var level: Int
    var levelTitle: String
    var xp: Int
    var nextLevelXp: Int
    var createdAt: String

    var xpFraction: Double {
        guard nextLevelXp > 0 else { return 0 }
        return min(1.0, max(0.0, Double(xp) / Double(nextLevelXp)))
    }

    init(
        title: String,
        description: String,
        level: Int,
        levelTitle: String,
        xp: Int,
        nextLevelXp: Int,
        createdAt: String
    ) {
        self.title = title
        self.description = description
        self.level = level
        self.levelTitle = levelTitle
        self.xp = xp
        self.nextLevelXp = nextLevelXp
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? 1
        levelTitle = try c.decodeIfPresent(String.self, forKey: .levelTitle) ?? "First Footstep"
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        nextLevelXp = try c.decodeIfPresent(Int.self, forKey: .nextLevelXp) ?? 100
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt) ?? ""
    }
}

struct MilestoneItem: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var title: String
    var description: String
    var progress: Int
    var status: String

    init(id: String, title: String, description: String, progress: Int, status: String) {
        self.id = id
        self.title = title
        self.description = description
        self.progress = progress
        self.status = status
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        progress = try c.decodeIfPresent(Int.self, forKey: .progress) ?? 0
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "upcoming"
    }
}

struct TodayStepItem: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var title: String
    var description: String
    var durationMinutes: Int
    var difficulty: String
    var status: String
    var artifactName: String?
    var completedAt: String?
    var partialNote: String?

    init(
        id: String,
        title: String,
        description: String,
        durationMinutes: Int = 15,
        difficulty: String = "steady",
        status: String = "pending",
        artifactName: String? = nil,
        completedAt: String? = nil,
        partialNote: String? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.durationMinutes = durationMinutes
        self.difficulty = difficulty
        self.status = status
        self.artifactName = artifactName
        self.completedAt = completedAt
        self.partialNote = partialNote
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        durationMinutes = try c.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? 15
        difficulty = try c.decodeIfPresent(String.self, forKey: .difficulty) ?? "steady"
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "pending"
        artifactName = try c.decodeIfPresent(String.self, forKey: .artifactName)
        completedAt = try c.decodeIfPresent(String.self, forKey: .completedAt)
        partialNote = try c.decodeIfPresent(String.self, forKey: .partialNote)
    }
}

struct TaskScreenshotDTO: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var filename: String
    var boxFileId: String?
    var boxWebUrl: String?
    var storage: String
    var uploadedAt: String
    var caption: String?

    var isStoredInBox: Bool {
        storage.lowercased().contains("box") || (boxFileId?.isEmpty == false)
    }

    init(
        id: String,
        filename: String,
        boxFileId: String? = nil,
        boxWebUrl: String? = nil,
        storage: String = "sprite",
        uploadedAt: String = "",
        caption: String? = nil
    ) {
        self.id = id
        self.filename = filename
        self.boxFileId = boxFileId
        self.boxWebUrl = boxWebUrl
        self.storage = storage
        self.uploadedAt = uploadedAt
        self.caption = caption
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        filename = try c.decodeIfPresent(String.self, forKey: .filename) ?? ""
        boxFileId = try c.decodeIfPresent(String.self, forKey: .boxFileId)
        boxWebUrl = try c.decodeIfPresent(String.self, forKey: .boxWebUrl)
        storage = try c.decodeIfPresent(String.self, forKey: .storage) ?? "sprite"
        uploadedAt = try c.decodeIfPresent(String.self, forKey: .uploadedAt) ?? ""
        caption = try c.decodeIfPresent(String.self, forKey: .caption)
    }
}

struct QuestTodoItem: Identifiable, Codable, Equatable, Sendable {
    var id: String
    var title: String
    var description: String
    var order: Int
    var difficulty: String
    var status: String
    var milestoneId: String?
    var artifactName: String?
    var completedAt: String?
    var partialNote: String?
    var screenshot: TaskScreenshotDTO?

    var isCompleted: Bool { status == "completed" }
    var isPartial: Bool { status == "partial" }
    var isPending: Bool { status != "completed" && status != "partial" }

    init(
        id: String,
        title: String,
        description: String = "",
        order: Int = 0,
        difficulty: String = "steady",
        status: String = "pending",
        milestoneId: String? = nil,
        artifactName: String? = nil,
        completedAt: String? = nil,
        partialNote: String? = nil,
        screenshot: TaskScreenshotDTO? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.order = order
        self.difficulty = difficulty
        self.status = status
        self.milestoneId = milestoneId
        self.artifactName = artifactName
        self.completedAt = completedAt
        self.partialNote = partialNote
        self.screenshot = screenshot
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        order = try c.decodeIfPresent(Int.self, forKey: .order) ?? 0
        difficulty = try c.decodeIfPresent(String.self, forKey: .difficulty) ?? "steady"
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "pending"
        milestoneId = try c.decodeIfPresent(String.self, forKey: .milestoneId)
        artifactName = try c.decodeIfPresent(String.self, forKey: .artifactName)
        completedAt = try c.decodeIfPresent(String.self, forKey: .completedAt)
        partialNote = try c.decodeIfPresent(String.self, forKey: .partialNote)
        screenshot = try c.decodeIfPresent(TaskScreenshotDTO.self, forKey: .screenshot)
    }
}

struct PfadSettingsState: Codable, Equatable, Sendable {
    var selectedProvider: String
    var plannerModel: String
    var agentModel: String

    static let `default` = PfadSettingsState(
        selectedProvider: "openrouter",
        plannerModel: "openai/gpt-6.2-sol",
        agentModel: "openai/gpt-6-luna"
    )

    init(
        selectedProvider: String = "openrouter",
        plannerModel: String = "openai/gpt-6.2-sol",
        agentModel: String = "openai/gpt-6-luna"
    ) {
        self.selectedProvider = selectedProvider
        self.plannerModel = plannerModel
        self.agentModel = agentModel
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        selectedProvider = try c.decodeIfPresent(String.self, forKey: .selectedProvider) ?? "openrouter"
        plannerModel = try c.decodeIfPresent(String.self, forKey: .plannerModel) ?? "openai/gpt-6.2-sol"
        agentModel = try c.decodeIfPresent(String.self, forKey: .agentModel) ?? "openai/gpt-6-luna"
    }
}

struct MomentumState: Codable, Equatable, Sendable {
    var activeDays: Int
    var completedSteps: Int
    var partialSteps: Int
    var lastCheckinAt: String?
    var lastActiveDate: String?
    var energyLevel: String?
    var coachNote: String?

    init(
        activeDays: Int = 0,
        completedSteps: Int = 0,
        partialSteps: Int = 0,
        lastCheckinAt: String? = nil,
        lastActiveDate: String? = nil,
        energyLevel: String? = nil,
        coachNote: String? = nil
    ) {
        self.activeDays = activeDays
        self.completedSteps = completedSteps
        self.partialSteps = partialSteps
        self.lastCheckinAt = lastCheckinAt
        self.lastActiveDate = lastActiveDate
        self.energyLevel = energyLevel
        self.coachNote = coachNote
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        activeDays = try c.decodeIfPresent(Int.self, forKey: .activeDays) ?? 0
        completedSteps = try c.decodeIfPresent(Int.self, forKey: .completedSteps) ?? 0
        partialSteps = try c.decodeIfPresent(Int.self, forKey: .partialSteps) ?? 0
        lastCheckinAt = try c.decodeIfPresent(String.self, forKey: .lastCheckinAt)
        lastActiveDate = try c.decodeIfPresent(String.self, forKey: .lastActiveDate)
        energyLevel = try c.decodeIfPresent(String.self, forKey: .energyLevel)
        coachNote = try c.decodeIfPresent(String.self, forKey: .coachNote)
    }
}

struct ScheduledCheckinItem: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var taskId: String?
    var label: String
    var scheduledFor: String
    var status: String

    init(id: String, taskId: String? = nil, label: String, scheduledFor: String, status: String) {
        self.id = id
        self.taskId = taskId
        self.label = label
        self.scheduledFor = scheduledFor
        self.status = status
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        taskId = try c.decodeIfPresent(String.self, forKey: .taskId)
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
        scheduledFor = try c.decodeIfPresent(String.self, forKey: .scheduledFor) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "scheduled"
    }
}

struct PfadState: Codable, Equatable, Sendable {
    var goal: GoalState?
    var milestones: [MilestoneItem]
    var todaySteps: [TodayStepItem]
    var quests: [QuestTodoItem]
    var customInstructions: String
    var settings: PfadSettingsState?
    var momentum: MomentumState
    var scheduledCheckins: [ScheduledCheckinItem]
    var updatedAt: String

    var effectiveQuests: [QuestTodoItem] {
        if !quests.isEmpty {
            return quests.sorted { $0.order < $1.order }
        }
        return todaySteps.enumerated().map { idx, step in
            QuestTodoItem(
                id: step.id,
                title: step.title,
                description: step.description,
                order: idx,
                difficulty: step.difficulty,
                status: step.status,
                milestoneId: nil,
                artifactName: step.artifactName,
                completedAt: step.completedAt,
                partialNote: step.partialNote,
                screenshot: nil
            )
        }
    }

    static let empty = PfadState(
        goal: nil,
        milestones: [],
        todaySteps: [],
        quests: [],
        customInstructions: "",
        settings: nil,
        momentum: MomentumState(activeDays: 0, completedSteps: 0, partialSteps: 0),
        scheduledCheckins: [],
        updatedAt: ""
    )

    init(
        goal: GoalState?,
        milestones: [MilestoneItem],
        todaySteps: [TodayStepItem],
        quests: [QuestTodoItem] = [],
        customInstructions: String = "",
        settings: PfadSettingsState? = nil,
        momentum: MomentumState,
        scheduledCheckins: [ScheduledCheckinItem],
        updatedAt: String
    ) {
        self.goal = goal
        self.milestones = milestones
        self.todaySteps = todaySteps
        self.quests = quests
        self.customInstructions = customInstructions
        self.settings = settings
        self.momentum = momentum
        self.scheduledCheckins = scheduledCheckins
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        goal = try c.decodeIfPresent(GoalState.self, forKey: .goal)
        milestones = try c.decodeIfPresent([MilestoneItem].self, forKey: .milestones) ?? []
        todaySteps = try c.decodeIfPresent([TodayStepItem].self, forKey: .todaySteps) ?? []
        quests = try c.decodeIfPresent([QuestTodoItem].self, forKey: .quests) ?? []
        customInstructions = try c.decodeIfPresent(String.self, forKey: .customInstructions) ?? ""
        settings = try c.decodeIfPresent(PfadSettingsState.self, forKey: .settings)
        momentum = try c.decodeIfPresent(MomentumState.self, forKey: .momentum) ?? MomentumState()
        scheduledCheckins = try c.decodeIfPresent([ScheduledCheckinItem].self, forKey: .scheduledCheckins) ?? []
        updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt) ?? ""
    }
}

struct ProviderInfoDTO: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var available: Bool
    var status: String
    var plannerModel: String
    var agentModel: String
    var reason: String?
    var manageUrl: String?

    init(
        id: String,
        name: String,
        available: Bool,
        status: String,
        plannerModel: String,
        agentModel: String,
        reason: String? = nil,
        manageUrl: String? = nil
    ) {
        self.id = id
        self.name = name
        self.available = available
        self.status = status
        self.plannerModel = plannerModel
        self.agentModel = agentModel
        self.reason = reason
        self.manageUrl = manageUrl
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? "openrouter"
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? id.capitalized
        available = try c.decodeIfPresent(Bool.self, forKey: .available) ?? false
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? (available ? "connected" : "unconfigured")
        plannerModel = try c.decodeIfPresent(String.self, forKey: .plannerModel) ?? "openai/gpt-6.2-sol"
        agentModel = try c.decodeIfPresent(String.self, forKey: .agentModel) ?? "openai/gpt-6-luna"
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
        manageUrl = try c.decodeIfPresent(String.self, forKey: .manageUrl)
    }
}

struct ArtifactInfo: Codable, Identifiable, Equatable, Sendable {
    var id: String { name }
    var name: String
    var title: String
    var mimeType: String
    var sizeBytes: Int
    var updatedAt: String
}

struct ChatMessageDTO: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var role: String
    var text: String
    var timestamp: String
    var toolNames: [String]?
}

struct LiveToolDTO: Codable, Identifiable, Equatable, Sendable {
    var id: String { callId }
    var callId: String
    var name: String
    var status: String
}

struct RunFailureDTO: Codable, Equatable, Sendable {
    var reason: String
    var detail: String?
}

struct LiveSnapshotDTO: Codable, Equatable, Sendable {
    var busy: Bool
    var streamingText: String
    var activeTools: [LiveToolDTO]
    var runFailure: RunFailureDTO?

    static let idle = LiveSnapshotDTO(busy: false, streamingText: "", activeTools: [], runFailure: nil)

    init(busy: Bool, streamingText: String, activeTools: [LiveToolDTO], runFailure: RunFailureDTO?) {
        self.busy = busy
        self.streamingText = streamingText
        self.activeTools = activeTools
        self.runFailure = runFailure
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        busy = try c.decodeIfPresent(Bool.self, forKey: .busy) ?? false
        streamingText = try c.decodeIfPresent(String.self, forKey: .streamingText) ?? ""
        activeTools = try c.decodeIfPresent([LiveToolDTO].self, forKey: .activeTools) ?? []
        runFailure = try c.decodeIfPresent(RunFailureDTO.self, forKey: .runFailure)
    }
}

struct FullSnapshotDTO: Codable, Equatable, Sendable {
    var state: PfadState
    var artifacts: [ArtifactInfo]
    var messages: [ChatMessageDTO]
    var live: LiveSnapshotDTO
    var model: String
    var spriteName: String
    var provider: String?
    var plannerModel: String?
    var providers: [ProviderInfoDTO]?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        state = try c.decodeIfPresent(PfadState.self, forKey: .state) ?? .empty
        artifacts = try c.decodeIfPresent([ArtifactInfo].self, forKey: .artifacts) ?? []
        messages = try c.decodeIfPresent([ChatMessageDTO].self, forKey: .messages) ?? []
        live = try c.decodeIfPresent(LiveSnapshotDTO.self, forKey: .live) ?? .idle
        model = try c.decodeIfPresent(String.self, forKey: .model) ?? "openai/gpt-6-luna"
        spriteName = try c.decodeIfPresent(String.self, forKey: .spriteName) ?? "pfad"
        provider = try c.decodeIfPresent(String.self, forKey: .provider)
        plannerModel = try c.decodeIfPresent(String.self, forKey: .plannerModel)
        providers = try c.decodeIfPresent([ProviderInfoDTO].self, forKey: .providers)
    }
}

struct StateEventPayload: Codable, Sendable {
    var state: PfadState
    var artifacts: [ArtifactInfo]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        state = try c.decodeIfPresent(PfadState.self, forKey: .state) ?? .empty
        artifacts = try c.decodeIfPresent([ArtifactInfo].self, forKey: .artifacts) ?? []
    }
}

struct MessagesEventPayload: Codable, Sendable {
    var messages: [ChatMessageDTO]
}

struct ConnectorStatusDTO: Codable, Equatable, Sendable, Identifiable {
    var provider: String
    var id: String
    var status: String
    var baseUrl: String
    var reason: String?
    var manageUrl: String?

    init(
        provider: String,
        id: String,
        status: String,
        baseUrl: String = "",
        reason: String? = nil,
        manageUrl: String? = nil
    ) {
        self.provider = provider
        self.id = id
        self.status = status
        self.baseUrl = baseUrl
        self.reason = reason
        self.manageUrl = manageUrl
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        provider = try c.decodeIfPresent(String.self, forKey: .provider) ?? "unknown"
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? provider
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "unconfigured"
        baseUrl = try c.decodeIfPresent(String.self, forKey: .baseUrl) ?? ""
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
        manageUrl = try c.decodeIfPresent(String.self, forKey: .manageUrl)
    }
}

struct ConnectorsMapDTO: Codable, Equatable, Sendable {
    var openrouter: ConnectorStatusDTO
    var deepgram: ConnectorStatusDTO
    var openai: ConnectorStatusDTO?
    var anthropic: ConnectorStatusDTO?
    var box: ConnectorStatusDTO?

    var allConnectors: [ConnectorStatusDTO] {
        [openrouter, deepgram] + [openai, anthropic, box].compactMap { $0 }
    }

    init(
        openrouter: ConnectorStatusDTO,
        deepgram: ConnectorStatusDTO,
        openai: ConnectorStatusDTO? = nil,
        anthropic: ConnectorStatusDTO? = nil,
        box: ConnectorStatusDTO? = nil
    ) {
        self.openrouter = openrouter
        self.deepgram = deepgram
        self.openai = openai
        self.anthropic = anthropic
        self.box = box
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        openrouter = try c.decodeIfPresent(ConnectorStatusDTO.self, forKey: .openrouter)
            ?? ConnectorStatusDTO(provider: "openrouter", id: "openrouter", status: "unknown")
        deepgram = try c.decodeIfPresent(ConnectorStatusDTO.self, forKey: .deepgram)
            ?? ConnectorStatusDTO(provider: "deepgram", id: "deepgram", status: "unknown")
        openai = try c.decodeIfPresent(ConnectorStatusDTO.self, forKey: .openai)
        anthropic = try c.decodeIfPresent(ConnectorStatusDTO.self, forKey: .anthropic)
        box = try c.decodeIfPresent(ConnectorStatusDTO.self, forKey: .box)
    }
}

struct HealthResponse: Codable, Equatable, Sendable {
    var ok: Bool
    var service: String
    var sprite: String
    var model: String
    var sqlitePath: String
    var connectors: ConnectorsMapDTO
    var timestamp: String
    var provider: String?
    var plannerModel: String?
    var agentModel: String?
    var providers: [ProviderInfoDTO]?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ok = try c.decodeIfPresent(Bool.self, forKey: .ok) ?? true
        service = try c.decodeIfPresent(String.self, forKey: .service) ?? "pfad"
        sprite = try c.decodeIfPresent(String.self, forKey: .sprite) ?? "pfad"
        model = try c.decodeIfPresent(String.self, forKey: .model) ?? "openai/gpt-6-luna"
        sqlitePath = try c.decodeIfPresent(String.self, forKey: .sqlitePath) ?? ""
        connectors = try c.decodeIfPresent(ConnectorsMapDTO.self, forKey: .connectors)
            ?? ConnectorsMapDTO(
                openrouter: ConnectorStatusDTO(provider: "openrouter", id: "openrouter", status: "unknown"),
                deepgram: ConnectorStatusDTO(provider: "deepgram", id: "deepgram", status: "unknown")
            )
        timestamp = try c.decodeIfPresent(String.self, forKey: .timestamp) ?? ""
        provider = try c.decodeIfPresent(String.self, forKey: .provider)
        plannerModel = try c.decodeIfPresent(String.self, forKey: .plannerModel)
        agentModel = try c.decodeIfPresent(String.self, forKey: .agentModel)
        providers = try c.decodeIfPresent([ProviderInfoDTO].self, forKey: .providers)
    }
}

struct ProvidersResponse: Codable, Equatable, Sendable {
    var selectedProvider: String
    var plannerModel: String
    var agentModel: String
    var providers: [ProviderInfoDTO]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        selectedProvider = try c.decodeIfPresent(String.self, forKey: .selectedProvider) ?? "openrouter"
        plannerModel = try c.decodeIfPresent(String.self, forKey: .plannerModel) ?? "openai/gpt-6.2-sol"
        agentModel = try c.decodeIfPresent(String.self, forKey: .agentModel) ?? "openai/gpt-6-luna"
        providers = try c.decodeIfPresent([ProviderInfoDTO].self, forKey: .providers) ?? []
    }
}

struct ProviderUpdateResponse: Codable, Sendable {
    var ok: Bool
    var state: PfadState
    var providers: [ProviderInfoDTO]?
}

struct ProviderErrorPayload: Codable, Equatable, Sendable {
    var error: String
    var code: String?
    var provider: String?
    var manageUrl: String?
}

struct ProviderConfigError: Equatable, Sendable, Identifiable {
    var id: String { "\(provider ?? "provider"):\(message)" }
    var message: String
    var provider: String?
    var manageUrl: String?
}

struct TranscriptionResult: Codable, Sendable {
    var text: String
    var confidence: Double?
    var durationSeconds: Double?
    var provider: String
}

struct StepCompleteResponse: Codable, Sendable {
    var ok: Bool
    var state: PfadState
}

struct StateUpdateResponse: Codable, Sendable {
    var ok: Bool
    var state: PfadState
}

struct GoalPlanResponse: Codable, Sendable {
    var ok: Bool
    var state: PfadState
    var plannerModel: String?
}

struct QuestMutationResponse: Codable, Sendable {
    var ok: Bool
    var quest: QuestTodoItem
    var state: PfadState
}

struct ScreenshotUploadResponse: Codable, Sendable {
    var ok: Bool
    var screenshot: TaskScreenshotDTO
    var boxUploaded: Bool
    var boxWarning: String?
    var state: PfadState

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ok = try c.decodeIfPresent(Bool.self, forKey: .ok) ?? true
        screenshot = try c.decode(TaskScreenshotDTO.self, forKey: .screenshot)
        boxUploaded = try c.decodeIfPresent(Bool.self, forKey: .boxUploaded) ?? screenshot.isStoredInBox
        boxWarning = try c.decodeIfPresent(String.self, forKey: .boxWarning)
        state = try c.decode(PfadState.self, forKey: .state)
    }
}

struct CheckinResponse: Codable, Sendable {
    var submissionId: String
    var status: String
    var reply: String?
    var error: String?
}
