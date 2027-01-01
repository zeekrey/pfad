import SwiftUI

struct ConnectorBannerView: View {
    let health: HealthResponse
    let onRefresh: () -> Void

    private var restrictedConnectors: [ConnectorStatusDTO] {
        health.connectors.allConnectors.filter { $0.status == "restricted" }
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
    @State private var isCoachNoteExpanded = false
    @State private var showAddQuestSheet = false

    private var isCompact: Bool { sizeClass == .compact }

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

                        if vm.state.goal == nil && vm.effectiveQuests.isEmpty {
                            GoalPlannerCard(vm: vm)
                        } else {
                            if let note = vm.state.momentum.coachNote, !note.isEmpty {
                                coachNoteCard(note)
                            }

                            nextUpSection

                            if !vm.accomplishedQuests.isEmpty {
                                recentlyAccomplishedSection
                            }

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
                ToolbarItem(placement: .topBarLeading) {
                    if vm.state.goal != nil {
                        Button {
                            Haptics.impact(.light)
                            vm.goalPlanError = nil
                            vm.showGoalPlannerSheet = true
                        } label: {
                            Label("New Goal", systemImage: "plus")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(PfadTheme.ink)
                        }
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    SettingsToolbarButton(status: vm.connectionStatus) {
                        vm.showSettingsSheet = true
                    }
                }
            }
            .sheet(isPresented: $showAddQuestSheet) {
                QuestEditorSheet(vm: vm, existingQuest: nil)
            }
        }
    }

    // MARK: - Editorial Header (Timeless, No Calendar Pressure)

    private var editorialHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(vm.state.goal == nil ? "YOUR PATH" : "NEXT UP")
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

                // Refined level & XP progress track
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

                // Timeless quest metrics strip
                HStack(spacing: 10) {
                    timelessMetricPill(value: "\(vm.completedQuestCount)", label: "Quests Done")
                    timelessMetricPill(value: "\(vm.remainingQuestCount)", label: "Remaining")
                    timelessMetricPill(value: "\(vm.questCompletionPercent)%", label: "Progress")
                }
                .padding(.top, 4)
            } else {
                Text("Pfad")
                    .font(.system(size: isCompact ? 36 : 44, weight: .semibold, design: .serif))
                    .foregroundStyle(PfadTheme.ink)

                Text("Define a long-term goal and focus on what moves you forward next.")
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.stone)
            }
        }
    }

    private func timelessMetricPill(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(.subheadline, design: .serif, weight: .semibold).monospacedDigit())
                .foregroundStyle(PfadTheme.ink)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(PfadTheme.stone)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .pfadCard(cornerRadius: 14)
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

    // MARK: - Next Up Quests (Top 1-3 Uncompleted Todos)

    private var nextUpSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Next Up")
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)

                Spacer()

                if vm.pendingQuests.count > 3 {
                    Button {
                        Haptics.impact(.light)
                        vm.selectedTab = .progress
                    } label: {
                        Text("All \(vm.pendingQuests.count) quests")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PfadTheme.gold)
                    }
                    .buttonStyle(.plain)
                } else if !vm.pendingQuests.isEmpty {
                    Text("\(vm.pendingQuests.count) remaining")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(PfadTheme.stone)
                }
            }

            if vm.nextUpQuests.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    if vm.effectiveQuests.isEmpty {
                        Text("No quests in your plan yet.")
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.stone)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(PfadTheme.gold)
                            Text("All planned quests accomplished!")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(PfadTheme.ink)
                        }
                        Text("Add a new quest to keep advancing, or start a fresh goal.")
                            .font(.footnote)
                            .foregroundStyle(PfadTheme.stone)
                    }

                    HStack(spacing: 10) {
                        Button {
                            showAddQuestSheet = true
                        } label: {
                            Label("Add Quest", systemImage: "plus")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.regular)

                        Button {
                            vm.selectedTab = .progress
                        } label: {
                            Text("Edit Plan")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.regular)
                    }
                }
                .padding(18)
                .pfadCard(cornerRadius: 22)
            } else {
                VStack(spacing: 12) {
                    ForEach(vm.nextUpQuests) { quest in
                        EditorialQuestCard(
                            quest: quest,
                            milestoneTitle: vm.milestone(for: quest.milestoneId)?.title,
                            onToggleComplete: {
                                Task { await vm.toggleQuest(quest) }
                            },
                            onLogPartial: {
                                Task {
                                    await vm.toggleQuest(
                                        quest,
                                        targetStatus: "partial",
                                        note: "Partial progress logged"
                                    )
                                }
                            },
                            onResetPending: {
                                Task { await vm.toggleQuest(quest, targetStatus: "pending") }
                            },
                            onOpenArtifact: { name in
                                Task { await vm.openArtifactByName(name) }
                            },
                            onShare: {
                                vm.openShareStudio(for: quest)
                            }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Recently Accomplished (with One-Tap Add Screenshot & Share)

    private var recentlyAccomplishedSection: some View {
        let recent = Array(vm.accomplishedQuests.reversed().prefix(3))

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Recently Accomplished")
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)
                Spacer()
                Text("\(vm.completedQuestCount) done")
                    .font(.caption.weight(.medium).monospacedDigit())
                    .foregroundStyle(PfadTheme.stone)
            }

            VStack(spacing: 10) {
                ForEach(recent) { quest in
                    AccomplishedQuestRow(
                        quest: quest,
                        thumbnail: quest.screenshot.flatMap { vm.screenshotImages[$0.filename] },
                        onShare: {
                            vm.openShareStudio(for: quest)
                        },
                        onReopen: {
                            Task { await vm.toggleQuest(quest, targetStatus: "pending") }
                        }
                    )
                    .task(id: quest.screenshot?.filename) {
                        if let filename = quest.screenshot?.filename {
                            await vm.loadScreenshotIfNeeded(filename: filename)
                        }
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
                    Text("ACTIVE MILESTONE")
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

private struct EditorialQuestCard: View {
    let quest: QuestTodoItem
    let milestoneTitle: String?
    let onToggleComplete: () -> Void
    let onLogPartial: () -> Void
    let onResetPending: () -> Void
    let onOpenArtifact: (String) -> Void
    let onShare: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button(action: onToggleComplete) {
                ZStack {
                    Circle()
                        .fill(quest.isCompleted ? PfadTheme.gold : (quest.isPartial ? PfadTheme.gold.opacity(0.16) : Color.clear))
                        .frame(width: 28, height: 28)
                    if quest.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                    } else if quest.isPartial {
                        Image(systemName: "circle.lefthalf.filled")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(PfadTheme.gold)
                    }
                }
                .overlay(
                    Circle()
                        .strokeBorder(
                            quest.isCompleted || quest.isPartial ? PfadTheme.gold : PfadTheme.stone.opacity(0.35),
                            lineWidth: 1.5
                        )
                )
                .frame(width: 28, height: 28)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .contentShape(Circle())
            .padding(.top, 1)
            .accessibilityLabel(quest.isCompleted ? "Mark quest pending" : "Mark quest accomplished")

            VStack(alignment: .leading, spacing: 6) {
                Text(quest.title)
                    .font(.headline)
                    .foregroundStyle(quest.isCompleted ? PfadTheme.stone : PfadTheme.ink)
                    .strikethrough(quest.isCompleted)
                    .fixedSize(horizontal: false, vertical: true)

                if !quest.description.isEmpty {
                    Text(quest.description)
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.stone)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 8) {
                    Text(quest.difficultyLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(PfadTheme.gold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(PfadTheme.gold.opacity(0.11), in: Capsule())

                    if let milestoneTitle, !milestoneTitle.isEmpty {
                        Text(milestoneTitle)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(PfadTheme.stone)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.black.opacity(0.05), in: Capsule())
                    }

                    if quest.isPartial {
                        Text("Partial")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(PfadTheme.gold)
                    }
                }
                .padding(.top, 2)

                if let artifact = quest.artifactName, !artifact.isEmpty {
                    Button {
                        onOpenArtifact(artifact)
                    } label: {
                        Label("Open guide", systemImage: "doc.text")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PfadTheme.gold)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }

            Spacer(minLength: 4)

            Menu {
                Button {
                    onToggleComplete()
                } label: {
                    Label(quest.isCompleted ? "Mark Pending" : "Mark Accomplished", systemImage: "checkmark.circle")
                }

                if !quest.isPartial {
                    Button {
                        onLogPartial()
                    } label: {
                        Label("Log Partial Progress", systemImage: "circle.lefthalf.filled")
                    }
                }

                if quest.status != "pending" {
                    Button {
                        onResetPending()
                    } label: {
                        Label("Reset to Pending", systemImage: "arrow.uturn.backward")
                    }
                }

                Divider()

                Button {
                    onShare()
                } label: {
                    Label("Add Screenshot & Share", systemImage: "square.and.arrow.up")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.stone.opacity(0.75))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Quest actions")
        }
        .padding(18)
        .pfadCard(cornerRadius: 22, highlighted: quest.isPartial)
    }
}

private struct AccomplishedQuestRow: View {
    let quest: QuestTodoItem
    let thumbnail: UIImage?
    let onShare: () -> Void
    let onReopen: () -> Void

    private var hasScreenshot: Bool { quest.screenshot != nil }

    var body: some View {
        HStack(spacing: 12) {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(PfadTheme.gold.opacity(0.35), lineWidth: 0.75)
                    )
            } else {
                ZStack {
                    Circle()
                        .fill(PfadTheme.gold.opacity(0.14))
                        .frame(width: 34, height: 34)
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(PfadTheme.gold)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(quest.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PfadTheme.ink)
                    .lineLimit(2)

                if let shot = quest.screenshot {
                    HStack(spacing: 4) {
                        Image(systemName: shot.isStoredInBox ? "checkmark.icloud" : "photo")
                            .font(.caption2)
                            .foregroundStyle(PfadTheme.gold)
                        Text(shot.isStoredInBox ? "Stored in Box" : "Screenshot attached")
                            .font(.caption2)
                            .foregroundStyle(PfadTheme.stone)
                    }
                }
            }

            Spacer(minLength: 6)

            Button(action: onShare) {
                Label(
                    hasScreenshot ? "Share Card" : "Add Screenshot & Share",
                    systemImage: hasScreenshot ? "square.and.arrow.up" : "camera.badge.ellipsis"
                )
                .font(.caption.weight(.semibold))
                .lineLimit(1)
            }
            .buttonStyle(.glass)
            .controlSize(.small)
        }
        .padding(14)
        .pfadCard(cornerRadius: 18)
        .contextMenu {
            Button(action: onShare) {
                Label(hasScreenshot ? "Share Card" : "Add Screenshot & Share", systemImage: "square.and.arrow.up")
            }
            Button(action: onReopen) {
                Label("Move Back to Pending", systemImage: "arrow.uturn.backward")
            }
        }
    }
}
