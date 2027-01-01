import SwiftUI

struct ProgressViewScreen: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var showAddQuestSheet: Bool = false
    @State private var editingQuest: QuestTodoItem?
    @State private var isReordering: Bool = false

    private var isCompact: Bool { sizeClass == .compact }

    var body: some View {
        NavigationStack {
            ZStack {
                MarbleBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Path")
                                .font(.system(size: isCompact ? 32 : 40, weight: .semibold, design: .serif))
                                .foregroundStyle(PfadTheme.ink)
                            Spacer()
                            if vm.state.goal != nil {
                                Button {
                                    Haptics.impact(.light)
                                    vm.goalPlanError = nil
                                    vm.showGoalPlannerSheet = true
                                } label: {
                                    Label("New Goal", systemImage: "sparkles")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.glass)
                                .controlSize(.small)
                            }
                        }

                        if let goal = vm.state.goal {
                            goalCard(goal)
                            questPlanSection
                            milestonesSection
                        } else {
                            GoalPlannerCard(vm: vm)
                        }

                        if !vm.state.scheduledCheckins.isEmpty {
                            scheduledSection
                        }

                        if !vm.artifacts.isEmpty || vm.state.goal != nil {
                            artifactsSection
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
            .sheet(isPresented: $showAddQuestSheet) {
                QuestEditorSheet(vm: vm, existingQuest: nil)
            }
            .sheet(item: $editingQuest) { quest in
                QuestEditorSheet(vm: vm, existingQuest: quest)
            }
        }
    }

    // MARK: - Goal Summary Card

    private func goalCard(_ goal: GoalState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text("LEVEL \(goal.level) · \(goal.levelTitle.uppercased())")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(PfadTheme.gold)

                Text(goal.title)
                    .font(.system(.title2, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                if !goal.description.isEmpty {
                    Text(goal.description)
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.stone)
                        .lineSpacing(2)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.black.opacity(0.07))
                        Capsule()
                            .fill(PfadTheme.goldGradient)
                            .frame(width: max(8, geo.size.width * goal.xpFraction))
                    }
                }
                .frame(height: 5)

                HStack {
                    Text("\(goal.xp) / \(goal.nextLevelXp) XP")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(PfadTheme.stone)
                    Spacer()
                    Text("\(vm.questCompletionPercent)% complete")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(PfadTheme.gold)
                }
            }

            // Timeless Quest Progression Metrics
            HStack(spacing: 0) {
                statBlock(value: "\(vm.completedQuestCount)", label: "Quests Done")
                Divider().frame(height: 28)
                statBlock(value: "\(vm.remainingQuestCount)", label: "Remaining")
                Divider().frame(height: 28)
                statBlock(value: "\(vm.questCompletionPercent)%", label: "Progress")
            }
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.03), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(20)
        .pfadCard(cornerRadius: 24, highlighted: true)
    }

    private func statBlock(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.headline, design: .serif, weight: .semibold).monospacedDigit())
                .foregroundStyle(PfadTheme.ink)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(PfadTheme.stone)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Editable Quest Plan Section

    private var questPlanSection: some View {
        let quests = vm.effectiveQuests

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text("Quest Plan")
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)

                if !quests.isEmpty {
                    Text("\(vm.completedQuestCount)/\(quests.count)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(PfadTheme.stone)
                }

                Spacer()

                if quests.count > 1 {
                    Button(isReordering ? "Done" : "Reorder") {
                        Haptics.impact(.light)
                        withAnimation(.spring(duration: 0.25)) {
                            isReordering.toggle()
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isReordering ? PfadTheme.gold : PfadTheme.stone)
                    .buttonStyle(.plain)
                }

                Button {
                    Haptics.impact(.light)
                    showAddQuestSheet = true
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.glass)
                .controlSize(.small)
            }

            if quests.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your quest list is empty.")
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.stone)
                    Button {
                        showAddQuestSheet = true
                    } label: {
                        Label("Add First Quest", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.glass)
                    .controlSize(.regular)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .pfadCard(cornerRadius: 20)
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(quests.enumerated()), id: \.element.id) { index, quest in
                        QuestPlanRow(
                            quest: quest,
                            index: index,
                            totalCount: quests.count,
                            milestoneTitle: vm.milestone(for: quest.milestoneId)?.title,
                            thumbnail: quest.screenshot.flatMap { vm.screenshotImages[$0.filename] },
                            isReordering: isReordering,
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
                            onEdit: {
                                editingQuest = quest
                            },
                            onDelete: {
                                Task { await vm.deleteQuest(quest) }
                            },
                            onMoveUp: {
                                Task { await vm.moveQuest(quest, offset: -1) }
                            },
                            onMoveDown: {
                                Task { await vm.moveQuest(quest, offset: 1) }
                            },
                            onShare: {
                                vm.openShareStudio(for: quest)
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
    }

    // MARK: - Milestones

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Milestones")
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(PfadTheme.ink)

            if vm.state.milestones.isEmpty {
                Text("No milestones yet.")
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.stone)
            } else {
                ForEach(vm.state.milestones) { ms in
                    let isCompleted = ms.status == "completed"
                    let isActive = ms.status == "active"

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: isCompleted ? "checkmark.circle.fill" : (isActive ? "circle.inset.filled" : "circle"))
                                .font(.subheadline)
                                .foregroundStyle(isCompleted || isActive ? PfadTheme.gold : PfadTheme.stone.opacity(0.45))

                            Text(ms.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(PfadTheme.ink)

                            Spacer()

                            Text("\(ms.progress)%")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(isCompleted || isActive ? PfadTheme.gold : PfadTheme.stone)
                        }

                        if !ms.description.isEmpty {
                            Text(ms.description)
                                .font(.subheadline)
                                .foregroundStyle(PfadTheme.stone)
                                .lineSpacing(2)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.black.opacity(0.07))
                                Capsule()
                                    .fill(PfadTheme.goldGradient)
                                    .frame(width: ms.progress > 0 ? max(6, geo.size.width * Double(ms.progress) / 100.0) : 0)
                            }
                        }
                        .frame(height: 4)
                    }
                    .padding(18)
                    .pfadCard(cornerRadius: 20, highlighted: isActive)
                }
            }
        }
    }

    // MARK: - Scheduled Check-ins

    private var scheduledSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Scheduled Check-ins")
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(PfadTheme.ink)

            ForEach(vm.state.scheduledCheckins) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.status == "delivered" ? "bell.fill" : "clock")
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.gold)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.label)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(PfadTheme.ink)
                        Text(formatTimestamp(item.scheduledFor))
                            .font(.caption)
                            .foregroundStyle(PfadTheme.stone)
                    }

                    Spacer()

                    Text(item.status.capitalized)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(PfadTheme.stone)
                }
                .padding(16)
                .pfadCard(cornerRadius: 18)
            }
        }
    }

    // MARK: - Artifacts

    private var artifactsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Practice Guides")
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(PfadTheme.ink)

            if vm.artifacts.isEmpty {
                Text("No guides yet.")
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.stone)
            } else {
                ForEach(vm.artifacts) { artifact in
                    Button {
                        Task { await vm.openArtifact(artifact) }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "doc.text")
                                .font(.body.weight(.medium))
                                .foregroundStyle(PfadTheme.gold)
                                .frame(width: 40, height: 40)
                                .background(PfadTheme.gold.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(artifact.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(PfadTheme.ink)
                                    .lineLimit(1)
                                Text(ByteCountFormatter.string(fromByteCount: Int64(artifact.sizeBytes), countStyle: .file))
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
                }
            }
        }
    }

    private func formatTimestamp(_ iso: String) -> String {
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = parser.date(from: iso) {
            return date.formatted(date: .abbreviated, time: .shortened)
        }
        let fallback = ISO8601DateFormatter()
        if let date = fallback.date(from: iso) {
            return date.formatted(date: .abbreviated, time: .shortened)
        }
        return iso
    }
}

private struct QuestPlanRow: View {
    let quest: QuestTodoItem
    let index: Int
    let totalCount: Int
    let milestoneTitle: String?
    let thumbnail: UIImage?
    let isReordering: Bool
    let onToggleComplete: () -> Void
    let onLogPartial: () -> Void
    let onResetPending: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onShare: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Button(action: onToggleComplete) {
                    ZStack {
                        Circle()
                            .fill(quest.isCompleted ? PfadTheme.gold : (quest.isPartial ? PfadTheme.gold.opacity(0.16) : Color.clear))
                            .frame(width: 24, height: 24)
                        if quest.isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                        } else if quest.isPartial {
                            Image(systemName: "circle.lefthalf.filled")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(PfadTheme.gold)
                        } else {
                            Text("\(index + 1)")
                                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                .foregroundStyle(PfadTheme.stone)
                        }
                    }
                    .overlay(
                        Circle()
                            .strokeBorder(
                                quest.isCompleted || quest.isPartial ? PfadTheme.gold : PfadTheme.stone.opacity(0.32),
                                lineWidth: 1.3
                            )
                    )
                    .frame(width: 24, height: 24)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .contentShape(Circle())
                .padding(.top, 2)
                .accessibilityLabel(quest.isCompleted ? "Mark quest pending" : "Mark quest accomplished")

                VStack(alignment: .leading, spacing: 4) {
                    Text(quest.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(quest.isCompleted ? PfadTheme.stone : PfadTheme.ink)
                        .strikethrough(quest.isCompleted)
                        .fixedSize(horizontal: false, vertical: true)

                    if !quest.description.isEmpty {
                        Text(quest.description)
                            .font(.caption)
                            .foregroundStyle(PfadTheme.stone)
                            .lineSpacing(2)
                            .lineLimit(2)
                    }

                    HStack(spacing: 6) {
                        Text(quest.difficultyLabel)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(PfadTheme.gold)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(PfadTheme.gold.opacity(0.11), in: Capsule())

                        if let milestoneTitle, !milestoneTitle.isEmpty {
                            Text(milestoneTitle)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(PfadTheme.stone)
                                .lineLimit(1)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Color.black.opacity(0.045), in: Capsule())
                        }

                        if quest.isPartial {
                            Text("Partial")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(PfadTheme.gold)
                        }
                    }
                    .padding(.top, 2)
                }

                Spacer(minLength: 4)

                if isReordering {
                    HStack(spacing: 4) {
                        Button(action: onMoveUp) {
                            Image(systemName: "chevron.up")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(index > 0 ? PfadTheme.ink : PfadTheme.stone.opacity(0.3))
                                .frame(width: 32, height: 32)
                                .background(Color.black.opacity(0.05), in: Circle())
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(index == 0)
                        .accessibilityLabel("Move quest up")

                        Button(action: onMoveDown) {
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(index < totalCount - 1 ? PfadTheme.ink : PfadTheme.stone.opacity(0.3))
                                .frame(width: 32, height: 32)
                                .background(Color.black.opacity(0.05), in: Circle())
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(index >= totalCount - 1)
                        .accessibilityLabel("Move quest down")
                    }
                } else {
                    Menu {
                        Button(action: onEdit) {
                            Label("Edit Quest", systemImage: "pencil")
                        }

                        Button(action: onToggleComplete) {
                            Label(
                                quest.isCompleted ? "Mark Pending" : "Mark Completed",
                                systemImage: "checkmark.circle"
                            )
                        }

                        if !quest.isPartial {
                            Button(action: onLogPartial) {
                                Label("Mark Partial", systemImage: "circle.lefthalf.filled")
                            }
                        }

                        if quest.status != "pending" {
                            Button(action: onResetPending) {
                                Label("Reset to Pending", systemImage: "arrow.uturn.backward")
                            }
                        }

                        Divider()

                        Button(action: onShare) {
                            Label(
                                quest.screenshot == nil ? "Attach Screenshot & Share" : "Share Progress Card",
                                systemImage: "square.and.arrow.up"
                            )
                        }

                        Divider()

                        Button(role: .destructive, action: onDelete) {
                            Label("Delete Quest", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.stone.opacity(0.75))
                            .frame(width: 28, height: 28)
                            .contentShape(Rectangle())
                    }
                }
            }

            // Accomplished quest screenshot & share footer
            if quest.isCompleted && !isReordering {
                HStack(spacing: 10) {
                    if let thumbnail {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 34, height: 34)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }

                    if let shot = quest.screenshot {
                        Label(
                            shot.isStoredInBox ? "Stored in Box" : "Screenshot saved",
                            systemImage: shot.isStoredInBox ? "checkmark.icloud" : "photo"
                        )
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(PfadTheme.stone)
                    }

                    Spacer()

                    Button(action: onShare) {
                        Label(
                            quest.screenshot == nil ? "Add Screenshot & Share" : "Share Card",
                            systemImage: "square.and.arrow.up"
                        )
                        .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                }
                .padding(.top, 2)
            }
        }
        .padding(16)
        .pfadCard(cornerRadius: 19, highlighted: quest.isPartial)
    }
}
