import SwiftUI

struct ConnectorBannerView: View {
    let health: HealthResponse
    let onRefresh: () -> Void

    private var restrictedConnectors: [ConnectorStatusDTO] {
        [health.connectors.openrouter, health.connectors.deepgram].filter { $0.status == "restricted" }
    }

    var body: some View {
        if !restrictedConnectors.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(PfadTheme.gold)
                    Text("Connector access required")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PfadTheme.ink)
                    Spacer()
                    Button("Re-check", action: onRefresh)
                        .buttonStyle(.glass)
                        .controlSize(.small)
                }

                Text("Allow `\(health.sprite)` in Fly.io to enable these connectors.")
                    .font(.footnote)
                    .foregroundStyle(PfadTheme.stone)

                HStack(spacing: 10) {
                    ForEach(restrictedConnectors, id: \.id) { connector in
                        if let manageUrl = connector.manageUrl, let url = URL(string: manageUrl) {
                            Link(destination: url) {
                                Label("Allow \(connector.provider.capitalized)", systemImage: "arrow.up.right")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.glass)
                            .controlSize(.small)
                        }
                    }
                }
            }
            .padding(16)
            .pfadCard(cornerRadius: 20, highlighted: true)
        }
    }
}

struct TodayView: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var customGoalInput = ""
    @State private var isCoachNoteExpanded = false

    private var isCompact: Bool { sizeClass == .compact }

    private let starterGoals: [(title: String, subtitle: String, icon: String, prompt: String)] = [
        (
            "Learn Jazz Piano",
            "Chord voicings & standards in 90 days",
            "pianokeys.inverse",
            "I want to learn jazz piano from scratch—playing basic standards with smooth chord voicings in 3 months. Please set my goal, milestones, today's first gentle steps, and a short starter chord guide."
        ),
        (
            "Run a Half Marathon",
            "12-week sustainable endurance build",
            "figure.run",
            "I want to train for my first half marathon over the next 12 weeks without burning out. Please set my goal, milestones, today's first steps, and a beginner pacing guide."
        ),
        (
            "Daily Sketching",
            "15-minute observational drawing practice",
            "pencil.and.scribble",
            "I want to build a calm 15-minute daily sketching habit to improve observational drawing. Please set my goal, milestones, today's steps, and a starter warm-up drill."
        )
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                MarbleBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        editorialHeader

                        if let health = vm.health {
                            ConnectorBannerView(health: health) {
                                Task { await vm.refreshHealthAndSnapshot() }
                            }
                        }

                        if let err = vm.bannerError {
                            errorBanner(err)
                        }

                        if vm.state.goal == nil && vm.state.todaySteps.isEmpty {
                            onboardingSection
                        } else {
                            if let note = vm.state.momentum.coachNote, !note.isEmpty {
                                coachNoteCard(note)
                            }

                            todayTasksSection

                            if let active = vm.activeMilestone {
                                horizonCard(active)
                            }
                        }
                    }
                    .padding(.horizontal, isCompact ? 20 : 32)
                    .padding(.top, 8)
                    .padding(.bottom, 118)
                    .frame(maxWidth: 760, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .scrollEdgeEffectStyle(.soft, for: .all)
                .refreshable {
                    await vm.refreshHealthAndSnapshot()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    SettingsToolbarButton(status: vm.connectionStatus) {
                        vm.showSettingsSheet = true
                    }
                }
            }
        }
    }

    // MARK: - Editorial Header

    private var editorialHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(PfadTheme.gold)

            if let goal = vm.state.goal {
                Text(goal.title)
                    .font(.system(size: isCompact ? 30 : 38, weight: .semibold, design: .serif))
                    .foregroundStyle(PfadTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                if !goal.description.isEmpty {
                    Text(goal.description)
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.stone)
                        .lineSpacing(2)
                        .lineLimit(3)
                }

                // Refined minimal level & XP progress track
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Level \(goal.level) · \(goal.levelTitle)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PfadTheme.ink.opacity(0.85))
                        Spacer()
                        Text("\(goal.xp) / \(goal.nextLevelXp) XP")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(PfadTheme.stone)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.black.opacity(0.07))
                            Capsule()
                                .fill(PfadTheme.goldGradient)
                                .frame(width: max(8, geo.size.width * goal.xpFraction))
                                .animation(.spring(duration: 0.6, bounce: 0.2), value: goal.xpFraction)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(.top, 6)
            } else {
                Text("Pfad")
                    .font(.system(size: isCompact ? 36 : 44, weight: .semibold, design: .serif))
                    .foregroundStyle(PfadTheme.ink)

                Text("Define a long-term goal and focus on today's steps.")
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.stone)
            }
        }
    }

    // MARK: - Coach Note

    private func coachNoteCard(_ note: String) -> some View {
        Button {
            withAnimation(.spring(duration: 0.28)) {
                isCoachNoteExpanded.toggle()
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(PfadTheme.goldGradient)
                    .frame(width: 2.5)
                    .padding(.vertical, 2)

                VStack(alignment: .leading, spacing: 4) {
                    Text(note)
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.ink.opacity(0.88))
                        .lineSpacing(3)
                        .lineLimit(isCoachNoteExpanded ? nil : 3)
                        .multilineTextAlignment(.leading)

                    if note.count > 130 {
                        Text(isCoachNoteExpanded ? "Show less" : "Read more")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(PfadTheme.gold)
                            .padding(.top, 2)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .pfadCard(cornerRadius: 20)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Error Banner

    private func errorBanner(_ err: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(.red)
            Text(err)
                .font(.footnote)
                .foregroundStyle(PfadTheme.ink)
            Spacer()
            if vm.connectionStatus == .unauthorized {
                Button("Settings") { vm.showSettingsSheet = true }
                    .buttonStyle(.glass)
                    .controlSize(.small)
            } else {
                Button("Dismiss") { vm.bannerError = nil }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(PfadTheme.stone)
            }
        }
        .padding(14)
        .pfadCard(cornerRadius: 18)
    }

    // MARK: - Onboarding

    private var onboardingSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 14) {
                Text("New Goal")
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)

                TextField("What are you working toward?", text: $customGoalInput, axis: .vertical)
                    .lineLimit(1...3)
                    .font(.body)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .submitLabel(.go)
                    .onSubmit { submitCustomGoal() }

                Button {
                    submitCustomGoal()
                } label: {
                    Text("Begin Path")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .disabled(customGoalInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.live.busy)
            }
            .padding(20)
            .pfadCard(cornerRadius: 24)

            VStack(alignment: .leading, spacing: 10) {
                Text("STARTER PATHS")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(PfadTheme.stone)
                    .padding(.leading, 4)

                VStack(spacing: 10) {
                    ForEach(starterGoals, id: \.title) { item in
                        Button {
                            Haptics.impact(.light)
                            Task { await vm.sendMessage(item.prompt, showOverlay: true) }
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: item.icon)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(PfadTheme.gold)
                                    .frame(width: 40, height: 40)
                                    .background(PfadTheme.gold.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(PfadTheme.ink)
                                    Text(item.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(PfadTheme.stone)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(PfadTheme.stone.opacity(0.5))
                            }
                            .padding(14)
                            .pfadCard(cornerRadius: 18)
                        }
                        .buttonStyle(.plain)
                        .disabled(vm.live.busy)
                    }
                }
            }
        }
    }

    private func submitCustomGoal() {
        let trimmed = customGoalInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        customGoalInput = ""
        Haptics.impact(.light)
        let prompt = "My long-term goal is: \(trimmed). Please set this goal with 3-4 realistic milestones, give me 1-3 approachable steps for today, and create a brief starter guide artifact if helpful."
        Task { await vm.sendMessage(prompt, showOverlay: true) }
    }

    // MARK: - Today's Steps

    private var todayTasksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today")
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)

                Spacer()

                if !vm.state.todaySteps.isEmpty {
                    Text("\(vm.completedTodayCount) of \(vm.state.todaySteps.count)")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(PfadTheme.stone)
                }
            }

            if vm.state.todaySteps.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text("No steps planned for today yet.")
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.stone)

                    Button {
                        Task {
                            await vm.sendMessage(
                                "Please give me 1–3 clear, focused steps for today aligned with my active milestone.",
                                showOverlay: true
                            )
                        }
                    } label: {
                        Text("Plan Today")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.regular)
                }
                .padding(18)
                .pfadCard(cornerRadius: 22)
            } else {
                VStack(spacing: 12) {
                    ForEach(vm.state.todaySteps) { step in
                        EditorialStepCard(
                            step: step,
                            onToggleComplete: {
                                Task { await vm.toggleStep(step) }
                            },
                            onLogPartial: {
                                Task {
                                    await vm.toggleStep(
                                        step,
                                        targetStatus: "partial",
                                        note: "Partial progress logged"
                                    )
                                }
                            },
                            onResetPending: {
                                Task { await vm.toggleStep(step, targetStatus: "pending") }
                            },
                            onOpenArtifact: { name in
                                Task { await vm.openArtifactByName(name) }
                            }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Current Milestone

    private func horizonCard(_ milestone: MilestoneItem) -> some View {
        Button {
            Haptics.impact(.light)
            vm.selectedTab = .progress
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("CURRENT MILESTONE")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.4)
                        .foregroundStyle(PfadTheme.gold)
                    Spacer()
                    Text("\(milestone.progress)%")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(PfadTheme.stone)
                }

                Text(milestone.title)
                    .font(.headline)
                    .foregroundStyle(PfadTheme.ink)
                    .multilineTextAlignment(.leading)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.black.opacity(0.07))
                        Capsule()
                            .fill(PfadTheme.goldGradient)
                            .frame(width: max(6, geo.size.width * Double(milestone.progress) / 100.0))
                    }
                }
                .frame(height: 4)
            }
            .padding(18)
            .pfadCard(cornerRadius: 22)
        }
        .buttonStyle(.plain)
    }
}

private struct EditorialStepCard: View {
    let step: TodayStepItem
    let onToggleComplete: () -> Void
    let onLogPartial: () -> Void
    let onResetPending: () -> Void
    let onOpenArtifact: (String) -> Void

    private var isDone: Bool { step.status == "completed" }
    private var isPartial: Bool { step.status == "partial" }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button(action: onToggleComplete) {
                ZStack {
                    Circle()
                        .fill(isDone ? PfadTheme.gold : (isPartial ? PfadTheme.gold.opacity(0.16) : Color.clear))
                        .frame(width: 28, height: 28)
                    if isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                    } else if isPartial {
                        Image(systemName: "circle.lefthalf.filled")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(PfadTheme.gold)
                    }
                }
                .overlay(
                    Circle()
                        .strokeBorder(
                            isDone || isPartial ? PfadTheme.gold : PfadTheme.stone.opacity(0.35),
                            lineWidth: 1.5
                        )
                )
                .frame(width: 40, height: 40)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(.top, -6)
            .padding(.leading, -6)
            .accessibilityLabel(isDone ? "Mark pending" : "Complete step")

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(step.title)
                        .font(.body.weight(.semibold))
                        .strikethrough(isDone, color: PfadTheme.stone)
                        .foregroundStyle(isDone ? PfadTheme.stone : PfadTheme.ink)

                    Spacer(minLength: 8)

                    Text("\(step.durationMinutes) min")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(PfadTheme.stone)
                }

                Text(step.description)
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.stone)
                    .lineSpacing(2)

                if let note = step.partialNote, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(PfadTheme.gold)
                        .padding(.top, 2)
                }

                if hasActionRow {
                    HStack(spacing: 10) {
                        if let artifact = step.artifactName, !artifact.isEmpty {
                            Button {
                                onOpenArtifact(artifact)
                            } label: {
                                Label("Guide", systemImage: "doc.text")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(PfadTheme.ink)
                            }
                            .buttonStyle(.glass)
                            .controlSize(.small)
                        }

                        if step.status == "pending" {
                            Button {
                                onLogPartial()
                            } label: {
                                Text("Log Partial")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(PfadTheme.ink)
                            }
                            .buttonStyle(.glass)
                            .controlSize(.small)
                        } else if isDone {
                            Text("Completed")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(PfadTheme.gold)
                        } else if isPartial {
                            Text("Partial")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(PfadTheme.gold)
                        }
                    }
                    .padding(.top, 6)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pfadCard(cornerRadius: 22, highlighted: isDone)
        .contextMenu {
            if !isDone {
                Button {
                    onToggleComplete()
                } label: {
                    Label("Mark Completed", systemImage: "checkmark.circle")
                }
            }
            if !isPartial {
                Button {
                    onLogPartial()
                } label: {
                    Label("Log Partial Progress", systemImage: "circle.lefthalf.filled")
                }
            }
            if step.status != "pending" {
                Button {
                    onResetPending()
                } label: {
                    Label("Mark Pending", systemImage: "arrow.uturn.backward")
                }
            }
            if let artifact = step.artifactName, !artifact.isEmpty {
                Button {
                    onOpenArtifact(artifact)
                } label: {
                    Label("Open Guide", systemImage: "doc.text")
                }
            }
        }
    }

    private var hasActionRow: Bool {
        (step.artifactName?.isEmpty == false) || step.status == "pending" || isDone || isPartial
    }
}
