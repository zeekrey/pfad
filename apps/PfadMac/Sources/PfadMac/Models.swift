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
}

struct MilestoneItem: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var title: String
    var description: String
    var progress: Int
    var status: String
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
}

struct MomentumState: Codable, Equatable, Sendable {
    var activeDays: Int
    var completedSteps: Int
    var partialSteps: Int
    var lastCheckinAt: String?
    var lastActiveDate: String?
    var energyLevel: String?
    var coachNote: String?
}

struct ScheduledCheckinItem: Codable, Identifiable, Equatable, Sendable {
    var id: String
    var taskId: String?
    var label: String
    var scheduledFor: String
    var status: String
}

struct PfadState: Codable, Equatable, Sendable {
    var goal: GoalState?
    var milestones: [MilestoneItem]
    var todaySteps: [TodayStepItem]
    var momentum: MomentumState
    var scheduledCheckins: [ScheduledCheckinItem]
    var updatedAt: String

    static let empty = PfadState(
        goal: nil,
        milestones: [],
        todaySteps: [],
        momentum: MomentumState(activeDays: 0, completedSteps: 0, partialSteps: 0),
        scheduledCheckins: [],
        updatedAt: ""
    )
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
}

struct FullSnapshotDTO: Codable, Equatable, Sendable {
    var state: PfadState
    var artifacts: [ArtifactInfo]
    var messages: [ChatMessageDTO]
    var live: LiveSnapshotDTO
    var model: String
    var spriteName: String
}

struct StateEventPayload: Codable, Sendable {
    var state: PfadState
    var artifacts: [ArtifactInfo]
}

struct MessagesEventPayload: Codable, Sendable {
    var messages: [ChatMessageDTO]
}

struct ConnectorStatusDTO: Codable, Equatable, Sendable {
    var provider: String
    var id: String
    var status: String
    var baseUrl: String
    var reason: String?
    var manageUrl: String?
}

struct ConnectorsMapDTO: Codable, Equatable, Sendable {
    var openrouter: ConnectorStatusDTO
    var deepgram: ConnectorStatusDTO
}

struct HealthResponse: Codable, Equatable, Sendable {
    var ok: Bool
    var service: String
    var sprite: String
    var model: String
    var sqlitePath: String
    var connectors: ConnectorsMapDTO
    var timestamp: String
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

struct CheckinResponse: Codable, Sendable {
    var submissionId: String
    var status: String
    var reply: String?
    var error: String?
}
