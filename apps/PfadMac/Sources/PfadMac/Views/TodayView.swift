import SwiftUI

struct ConnectorBannerView: View {
    let health: HealthResponse
    let onRefresh: () -> Void

    private var restrictedConnectors: [ConnectorStatusDTO] {
        health.connectors.allConnectors.filter { $0.status.lowercased() == "restricted" }
    }

    var body: some View {
        if !restrictedConnectors.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.orange)
                    Text("Sprites Connectors need access for `\(health.sprite)`")
                        .font(.headline)
                    Spacer()
                    Button("Re-check", action: onRefresh)
                        .buttonStyle(.glass)
                        .controlSize(.small)
                }

                Text("Grant `\(health.sprite)` access in the Fly.io dashboard—no restart needed.")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(restrictedConnectors, id: \.id) { connector in
                        if let manageUrl = connector.manageUrl, let url = URL(string: manageUrl) {
                            Link(destination: url) {
                                Label("Allow \(connector.provider.capitalized)", systemImage: "arrow.up.right.square")
                            }
                            .buttonStyle(.glassProminent)
                            .tint(.orange)
                            .controlSize(.small)
                        }
                    }
                }
            }
            .padding(16)
            .glassEffect(.regular.tint(.orange.opacity(0.14)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}

/// Full-bleed atmospheric alpine/trail hero artwork inspired by Apple's Landmarks Liquid Glass design.
struct PathHeroBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.16, blue: 0.24),
                    Color(red: 0.08, green: 0.30, blue: 0.36),
                    Color(red: 0.16, green: 0.45, blue: 0.46),
                    Color(red: 0.85, green: 0.62, blue: 0.42).opacity(0.55)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Warm sunrise glow
            RadialGradient(
                colors: [
                    Color(red: 1.0, green: 0.78, blue: 0.52).opacity(0.38),
                    Color.clear
                ],
                center: UnitPoint(x: 0.82, y: 0.24),
                startRadius: 10,
                endRadius: 340
            )

            // Layered mountain silhouettes & winding trail
            Canvas { context, size in
                let w = size.width
                let h = size.height

                var ridge1 = Path()
                ridge1.move(to: CGPoint(x: 0, y: h * 0.74))
                ridge1.addCurve(
                    to: CGPoint(x: w * 0.42, y: h * 0.50),
                    control1: CGPoint(x: w * 0.15, y: h * 0.62),
                    control2: CGPoint(x: w * 0.28, y: h * 0.44)
                )
                ridge1.addCurve(
                    to: CGPoint(x: w, y: h * 0.64),
                    control1: CGPoint(x: w * 0.62, y: h * 0.58),
                    control2: CGPoint(x: w * 0.82, y: h * 0.42)
                )
                ridge1.addLine(to: CGPoint(x: w, y: h))
                ridge1.addLine(to: CGPoint(x: 0, y: h))
                ridge1.closeSubpath()
                context.fill(ridge1, with: .color(Color.white.opacity(0.08)))

                var ridge2 = Path()
                ridge2.move(to: CGPoint(x: 0, y: h * 0.84))
                ridge2.addCurve(
                    to: CGPoint(x: w * 0.55, y: h * 0.66),
                    control1: CGPoint(x: w * 0.20, y: h * 0.70),
                    control2: CGPoint(x: w * 0.36, y: h * 0.80)
                )
                ridge2.addCurve(
                    to: CGPoint(x: w, y: h * 0.78),
                    control1: CGPoint(x: w * 0.74, y: h * 0.54),
                    control2: CGPoint(x: w * 0.88, y: h * 0.72)
                )
                ridge2.addLine(to: CGPoint(x: w, y: h))
                ridge2.addLine(to: CGPoint(x: 0, y: h))
                ridge2.closeSubpath()
                context.fill(ridge2, with: .color(Color.black.opacity(0.16)))

                var trail = Path()
                trail.move(to: CGPoint(x: w * 0.08, y: h * 0.96))
                trail.addCurve(
                    to: CGPoint(x: w * 0.78, y: h * 0.56),
                    control1: CGPoint(x: w * 0.34, y: h * 0.86),
                    control2: CGPoint(x: w * 0.54, y: h * 0.62)
                )
                context.stroke(
                    trail,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.05),
                            Color(red: 0.65, green: 0.96, blue: 0.90).opacity(0.45),
                            Color(red: 1.0, green: 0.86, blue: 0.64).opacity(0.55)
                        ]),
                        startPoint: CGPoint(x: 0, y: h),
                        endPoint: CGPoint(x: w * 0.8, y: h * 0.5)
                    ),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [6, 7])
                )
            }

            // Soft bottom fade into window surface
            LinearGradient(
                colors: [
                    Color.clear,
                    Color.clear,
                    Color(nsColor: .windowBackgroundColor).opacity(0.85),
                    Color(nsColor: .windowBackgroundColor)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

struct TodayView: View {
    @Bindable var vm: PfadViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Full-bleed Landmarks-style Hero Header extending behind toolbar & Liquid Glass sidebar
                heroHeader
                    .background {
                        PathHeroBackdrop()
                            .backgroundExtensionEffect()
                    }

                // Main Content Body
                VStack(alignment: .leading, spacing: 24) {
                    if let health = vm.health {
                        ConnectorBannerView(health: health) {
                            Task { await vm.refreshHealthAndSnapshot() }
                        }
                    }

                    if let err = vm.bannerError {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(err)
                                .font(.callout)
                            Spacer()
                            Button("Dismiss") { vm.bannerError = nil }
                                .buttonStyle(.borderless)
                        }
                        .padding(14)
                        .background(Color.red.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    if vm.state.goal == nil && vm.effectiveQuests.isEmpty {
                        GoalCreatorCard(vm: vm)
                    } else {
                        if let justCompleted = vm.recentlyCompletedQuest {
                            accomplishmentCelebrationBanner(justCompleted)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        nextUpSection

                        if !vm.completedQuests.isEmpty {
                            recentlyAccomplishedSection
                        }

                        if let active = vm.activeMilestone {
                            horizonCard(active)
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 8)
                .padding(.bottom, 130) // room for floating Liquid Glass Push-to-Talk dock
                .frame(maxWidth: 900, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .ignoresSafeArea(edges: .top)
        .scrollEdgeEffectStyle(.soft, for: .all)
        .navigationTitle("")
    }

    private var heroHeader: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .center, spacing: 24) {
                LevelProgressRing(goal: vm.state.goal)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Text("NEXT UP · FOCUS QUEUE")
                            .font(.caption.weight(.semibold))
                            .tracking(1.2)
                            .foregroundStyle(.white.opacity(0.78))

                        if vm.state.goal != nil {
                            Button {
                                vm.showNewGoalSheet = true
                            } label: {
                                Label("New Goal", systemImage: "plus.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .glassEffect(.clear.interactive(), in: .capsule)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if let goal = vm.state.goal {
                        Text(goal.title)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(2)

                        Text(goal.description)
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.86))
                            .lineLimit(2)
                    } else {
                        Text("Chart Your Path")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Enter a goal below to generate an ordered quest plan—or hold the microphone to talk it through with Pfad.")
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.86))
                            .frame(maxWidth: 540, alignment: .leading)
                    }

                    // Timeless Quest Progress Glass Capsules
                    HStack(spacing: 10) {
                        heroMetricPill(
                            icon: "checkmark.circle.fill",
                            text: "\(vm.completedQuestsCount) Quests Done"
                        )
                        heroMetricPill(
                            icon: "list.bullet.circle.fill",
                            text: "\(vm.pendingQuestsCount) Remaining"
                        )
                        if vm.totalQuestsCount > 0 {
                            heroMetricPill(
                                icon: "chart.line.uptrend.xyaxis",
                                text: "\(vm.completionPercent)% Complete"
                            )
                        }
                        if vm.partialQuestsCount > 0 {
                            heroMetricPill(
                                icon: "circle.lefthalf.filled",
                                text: "\(vm.partialQuestsCount) Partial Momentum"
                            )
                        }
                    }
                    .padding(.top, 4)
                }

                Spacer(minLength: 0)
            }

            if let note = vm.state.momentum.coachNote, !note.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Color(red: 0.65, green: 0.96, blue: 0.90))
                        .padding(.top, 2)
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.92))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .padding(.top, 64)
        .padding(.bottom, 34)
        .padding(.horizontal, 28)
        .frame(maxWidth: 900, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func heroMetricPill(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .glassEffect(.clear, in: .capsule)
    }

    private func accomplishmentCelebrationBanner(_ quest: QuestTodoItem) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.18))
                    .frame(width: 42, height: 42)
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Quest Accomplished · +35 XP")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.green)
                Text("“\(quest.title)” — capture your win with a screenshot & shareable progress card.")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }

            Spacer()

            Button {
                vm.openShareStudio(for: quest)
            } label: {
                Label("Add Screenshot & Share", systemImage: "photo.badge.plus")
            }
            .buttonStyle(.glassProminent)
            .tint(.teal)
            .controlSize(.regular)

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    vm.recentlyCompletedQuest = nil
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .glassEffect(.regular.tint(.green.opacity(0.14)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var nextUpSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next Up")
                        .font(.title2.weight(.bold))
                    Text("Your next 1–3 pending quests—move at your own pace, no daily deadlines.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 8) {
                    if vm.totalQuestsCount > 0 {
                        Text("\(vm.completedQuestsCount) / \(vm.totalQuestsCount) done")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.teal)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(.teal.opacity(0.12), in: Capsule())
                    }

                    Button {
                        vm.showCreateQuestSheet = true
                    } label: {
                        Label("Add Quest", systemImage: "plus")
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)

                    Button {
                        vm.selectedTab = .progress
                    } label: {
                        Label("Edit Plan", systemImage: "list.number")
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                }
            }

            if vm.nextUpQuests.isEmpty {
                if !vm.completedQuests.isEmpty {
                    allQuestsAccomplishedCard
                } else {
                    emptyQueueCard
                }
            } else {
                VStack(spacing: 12) {
                    ForEach(vm.nextUpQuests) { quest in
                        NextUpQuestCard(
                            quest: quest,
                            milestoneTitle: vm.milestone(for: quest.milestoneId)?.title,
                            onToggleComplete: {
                                Task { await vm.completeQuest(quest) }
                            },
                            onLogPartial: {
                                Task { await vm.completeQuest(quest, targetStatus: "partial", note: "Made partial progress on this quest") }
                            },
                            onEdit: {
                                vm.editingQuest = quest
                            },
                            onOpenArtifact: { name in
                                Task { await vm.openArtifactByName(name) }
                            }
                        )
                    }
                }

                if vm.pendingQuestsCount > vm.nextUpQuests.count {
                    HStack {
                        Text("+\(vm.pendingQuestsCount - vm.nextUpQuests.count) more quests queued in your plan")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("View Full Quest Plan →") {
                            vm.selectedTab = .progress
                        }
                        .buttonStyle(.borderless)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.teal)
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    private var emptyQueueCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(.teal)
            VStack(alignment: .leading, spacing: 3) {
                Text("No pending quests yet")
                    .font(.headline)
                Text("Add a quest manually or ask Pfad to design the next set of quests for your goal.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Add Quest") {
                vm.showCreateQuestSheet = true
            }
            .buttonStyle(.glass)

            Button("Generate with Coach") {
                Task {
                    await vm.sendMessage("Please add 3 clear, focused next-up quests aligned with my active milestone.", showOverlay: true)
                }
            }
            .buttonStyle(.glassProminent)
            .tint(.teal)
        }
        .padding(20)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var allQuestsAccomplishedCard: some View {
        HStack(spacing: 16) {
            Image(systemName: "trophy.fill")
                .font(.largeTitle)
                .foregroundStyle(.yellow)
            VStack(alignment: .leading, spacing: 4) {
                Text("Every quest in your queue is accomplished!")
                    .font(.headline)
                Text("Celebrate with a shareable progress card, add more quests, or chart your next big goal.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let latestDone = vm.completedQuests.last {
                Button {
                    vm.openShareStudio(for: latestDone)
                } label: {
                    Label("Share Card", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.glassProminent)
                .tint(.teal)
            }
            Button("New Goal") {
                vm.showNewGoalSheet = true
            }
            .buttonStyle(.glass)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(.green.opacity(0.30), lineWidth: 1)
                )
        )
    }

    private var recentlyAccomplishedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Recently Accomplished")
                        .font(.title3.weight(.bold))
                    Text("Attach a screenshot to archive in Box and generate an editorial progress card.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if vm.completedQuests.count > 4 {
                    Button("See all \(vm.completedQuests.count)") {
                        vm.selectedTab = .progress
                    }
                    .buttonStyle(.borderless)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.teal)
                }
            }

            VStack(spacing: 10) {
                ForEach(Array(vm.completedQuests.suffix(4).reversed())) { quest in
                    AccomplishedQuestCompactRow(
                        quest: quest,
                        screenshotImage: quest.screenshot.flatMap { vm.screenshotImages[$0.filename] },
                        onOpenShareStudio: {
                            vm.openShareStudio(for: quest)
                        },
                        onReopen: {
                            Task { await vm.completeQuest(quest, targetStatus: "pending") }
                        }
                    )
                    .task(id: quest.screenshot?.filename) {
                        if let filename = quest.screenshot?.filename, !filename.isEmpty {
                            await vm.loadScreenshot(filename: filename)
                        }
                    }
                }
            }
        }
    }

    private func horizonCard(_ milestone: MilestoneItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("CURRENT MILESTONE", systemImage: "flag.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.teal)
                Spacer()
                Button("View Quest Plan") {
                    vm.selectedTab = .progress
                }
                .buttonStyle(.borderless)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.teal)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(milestone.title)
                    .font(.headline)
                Spacer()
                Text("\(milestone.progress)%")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.teal)
            }

            Text(milestone.description)
                .font(.callout)
                .foregroundStyle(.secondary)

            ProgressView(value: Double(milestone.progress), total: 100)
                .tint(.teal)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                )
        )
    }
}

private struct LevelProgressRing: View {
    let goal: GoalState?

    private var level: Int { goal?.level ?? 1 }
    private var levelTitle: String { goal?.levelTitle ?? "First Footstep" }
    private var fraction: Double { goal?.xpFraction ?? 0.08 }
    private var xpSubtitle: String {
        if let goal {
            return "\(goal.xp) / \(goal.nextLevelXp) XP"
        }
        return "Ready to begin"
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.18), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: max(0.05, fraction))
                    .stroke(
                        AngularGradient(
                            colors: [
                                Color(red: 0.45, green: 0.95, blue: 0.85),
                                Color(red: 0.98, green: 0.84, blue: 0.56),
                                Color(red: 0.45, green: 0.95, blue: 0.85)
                            ],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.6, bounce: 0.25), value: fraction)

                VStack(spacing: 1) {
                    Text("LEVEL")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.75))
                    Text("\(level)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 112, height: 112)
            .padding(10)
            .glassEffect(.clear, in: .circle)

            VStack(spacing: 2) {
                Text(levelTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                Text(xpSubtitle)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.78))
            }
        }
    }
}

private struct NextUpQuestCard: View {
    let quest: QuestTodoItem
    let milestoneTitle: String?
    let onToggleComplete: () -> Void
    let onLogPartial: () -> Void
    let onEdit: () -> Void
    let onOpenArtifact: (String) -> Void

    private var isDone: Bool { quest.status == "completed" }
    private var isPartial: Bool { quest.status == "partial" }

    private var difficultyColor: Color {
        switch quest.difficulty.lowercased() {
        case "gentle": return .teal
        case "stretch": return .indigo
        default: return .blue
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Tactile Complete Circle
            Button(action: onToggleComplete) {
                ZStack {
                    Circle()
                        .fill(isDone ? Color.green : (isPartial ? Color.teal.opacity(0.18) : Color.primary.opacity(0.05)))
                        .frame(width: 34, height: 34)
                    Image(systemName: isDone ? "checkmark" : (isPartial ? "circle.lefthalf.filled" : ""))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(isDone ? .white : .teal)
                }
                .overlay(
                    Circle()
                        .strokeBorder(isDone ? Color.green : (isPartial ? Color.teal : Color.secondary.opacity(0.35)), lineWidth: 1.5)
                )
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .contentShape(Circle())
            .padding(.top, 2)
            .help("Accomplish quest (+35 XP)")

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    Text("#\(quest.order + 1)")
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(.secondary)

                    Text(quest.title)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Spacer()

                    if let milestoneTitle, !milestoneTitle.isEmpty {
                        Label(milestoneTitle, systemImage: "flag.fill")
                            .font(.caption2.weight(.medium))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(.primary.opacity(0.06), in: Capsule())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Text(quest.difficulty.capitalized)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(difficultyColor.opacity(0.14), in: Capsule())
                        .foregroundStyle(difficultyColor)
                }

                if !quest.description.isEmpty {
                    Text(quest.description)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                if let note = quest.partialNote, !note.isEmpty {
                    Label(note, systemImage: "leaf.fill")
                        .font(.caption)
                        .foregroundStyle(.teal)
                }

                HStack(spacing: 10) {
                    Button(action: onToggleComplete) {
                        Label("Complete (+35 XP)", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.teal)
                    .controlSize(.small)

                    if quest.status == "pending" {
                        Button(action: onLogPartial) {
                            Label("Log Partial (+20 XP)", systemImage: "circle.lefthalf.filled")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    } else if isPartial {
                        Label("Partial Momentum · +20 XP", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.teal)
                    }

                    if let artifact = quest.artifactName, !artifact.isEmpty {
                        Button {
                            onOpenArtifact(artifact)
                        } label: {
                            Label("Open Guide", systemImage: "doc.text.fill")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    }

                    Spacer()

                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                            .font(.caption)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                    .help("Edit quest")
                }
                .padding(.top, 2)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            isPartial ? Color.teal.opacity(0.32) : Color.primary.opacity(0.06),
                            lineWidth: 1
                        )
                )
        )
    }
}

private struct AccomplishedQuestCompactRow: View {
    let quest: QuestTodoItem
    let screenshotImage: NSImage?
    let onOpenShareStudio: () -> Void
    let onReopen: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            if let screenshotImage {
                Image(nsImage: screenshotImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 42)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(.green.opacity(0.45), lineWidth: 1)
                    )
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.green.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.green)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(quest.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text("Accomplished")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.green)

                    if let shot = quest.screenshot {
                        HStack(spacing: 4) {
                            Image(systemName: shot.isStoredInBox ? "shippingbox.fill" : "photo.fill")
                                .font(.caption2)
                            Text(shot.isStoredInBox ? "Stored in Box" : "Saved on Sprite")
                                .font(.caption2.weight(.medium))
                        }
                        .foregroundStyle(shot.isStoredInBox ? .teal : .secondary)
                    }
                }
            }

            Spacer()

            Button(action: onOpenShareStudio) {
                Label(
                    quest.screenshot != nil ? "Share Card" : "Add Screenshot & Share",
                    systemImage: quest.screenshot != nil ? "square.and.arrow.up" : "photo.badge.plus"
                )
            }
            .buttonStyle(.glass)
            .controlSize(.small)

            Button(action: onReopen) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Move back to pending")
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.green.opacity(0.22), lineWidth: 1)
                )
        )
    }
}
