import SwiftUI
import UniformTypeIdentifiers

private enum QuestFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case pending = "Pending"
    case accomplished = "Accomplished"

    var id: String { rawValue }
}

struct ProgressViewScreen: View {
    @Bindable var vm: PfadViewModel
    @State private var filter: QuestFilter = .all
    @State private var draggedQuestId: String?

    private var filteredQuests: [QuestTodoItem] {
        switch filter {
        case .all:
            return vm.effectiveQuests
        case .pending:
            return vm.pendingQuests
        case .accomplished:
            return vm.completedQuests
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let goal = vm.state.goal {
                    goalCard(goal)
                } else {
                    GoalCreatorCard(vm: vm)
                }

                momentumGrid
                questListSection
                milestonesSection
                scheduledSection
                artifactsSection
            }
            .padding(.horizontal, 28)
            .padding(.top, 20)
            .padding(.bottom, 130) // clear of floating Liquid Glass Push-to-Talk dock
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .scrollEdgeEffectStyle(.soft, for: .all)
        .navigationTitle("Quest Plan")
    }

    private func goalCard(_ goal: GoalState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("ACTIVE GOAL")
                        .font(.caption.weight(.bold))
                        .tracking(1.1)
                        .foregroundStyle(.teal)
                    Text(goal.title)
                        .font(.title.weight(.bold))
                    Text(goal.description)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 8) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Level \(goal.level)")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.teal)
                        Text(goal.levelTitle)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button {
                        vm.showNewGoalSheet = true
                    } label: {
                        Label("New Goal", systemImage: "sparkles")
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: goal.xpFraction)
                    .tint(.teal)
                HStack {
                    Text("\(goal.xp) / \(goal.nextLevelXp) XP toward Level \(goal.level + 1)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(vm.completedQuestsCount) of \(vm.totalQuestsCount) quests accomplished")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(.teal.opacity(0.22), lineWidth: 1)
                )
        )
    }

    private var momentumGrid: some View {
        HStack(spacing: 14) {
            statTile(
                title: "Quests Done",
                value: "\(vm.completedQuestsCount)",
                icon: "checkmark.circle.fill",
                tint: .green
            )
            statTile(
                title: "Remaining",
                value: "\(vm.pendingQuestsCount)",
                icon: "list.bullet.circle.fill",
                tint: .blue
            )
            statTile(
                title: "Completion",
                value: "\(vm.completionPercent)%",
                icon: "chart.line.uptrend.xyaxis",
                tint: .teal
            )
            statTile(
                title: "Partial Momentum",
                value: "\(vm.partialQuestsCount)",
                icon: "circle.lefthalf.filled",
                tint: .orange
            )
        }
    }

    private func statTile(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
            Text(value)
                .font(.title.weight(.bold).monospacedDigit())
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                )
        )
    }

    // MARK: - Full Ordered Editable Quest List

    private var questListSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ordered Quest List")
                        .font(.title3.weight(.bold))
                    Text("Drag quests or use the arrows to reorder what surfaces in Next Up.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Picker("Filter", selection: $filter) {
                    ForEach(QuestFilter.allCases) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 240)

                Button {
                    vm.showCreateQuestSheet = true
                } label: {
                    Label("Add Quest", systemImage: "plus")
                }
                .buttonStyle(.glassProminent)
                .tint(.teal)
                .controlSize(.small)
            }

            if filteredQuests.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(vm.effectiveQuests.isEmpty ? "No quests in your plan yet." : "No quests match the “\(filter.rawValue)” filter.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    if vm.effectiveQuests.isEmpty {
                        Button {
                            vm.showCreateQuestSheet = true
                        } label: {
                            Label("Add First Quest", systemImage: "plus")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                let allIds = vm.effectiveQuests.map(\.id)
                VStack(spacing: 10) {
                    ForEach(filteredQuests) { quest in
                        let globalIndex = allIds.firstIndex(of: quest.id) ?? 0
                        QuestPlanRow(
                            quest: quest,
                            displayIndex: globalIndex + 1,
                            canMoveUp: filter == .all && globalIndex > 0,
                            canMoveDown: filter == .all && globalIndex < allIds.count - 1,
                            milestoneTitle: vm.milestone(for: quest.milestoneId)?.title,
                            screenshotImage: quest.screenshot.flatMap { vm.screenshotImages[$0.filename] },
                            isDragging: draggedQuestId == quest.id,
                            onSetStatus: { status in
                                Task { await vm.completeQuest(quest, targetStatus: status) }
                            },
                            onMoveUp: {
                                Task { await vm.moveQuest(id: quest.id, direction: -1) }
                            },
                            onMoveDown: {
                                Task { await vm.moveQuest(id: quest.id, direction: 1) }
                            },
                            onEdit: {
                                vm.editingQuest = quest
                            },
                            onDelete: {
                                Task { await vm.deleteQuest(quest) }
                            },
                            onOpenShareStudio: {
                                vm.openShareStudio(for: quest)
                            },
                            onOpenArtifact: { name in
                                Task { await vm.openArtifactByName(name) }
                            }
                        )
                        .task(id: quest.screenshot?.filename) {
                            if let filename = quest.screenshot?.filename, !filename.isEmpty {
                                await vm.loadScreenshot(filename: filename)
                            }
                        }
                        .onDrag {
                            draggedQuestId = quest.id
                            return NSItemProvider(object: quest.id as NSString)
                        }
                        .onDrop(
                            of: [.text],
                            delegate: QuestReorderDropDelegate(
                                targetQuestId: quest.id,
                                draggedQuestId: $draggedQuestId,
                                onReorder: { fromId, toId in
                                    Task { await vm.reorderQuest(draggedId: fromId, targetId: toId) }
                                }
                            )
                        )
                    }
                }
            }
        }
    }

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Milestones")
                .font(.title3.weight(.bold))

            if vm.state.milestones.isEmpty {
                Text("Milestones appear once you generate a goal plan with Pfad.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(vm.state.milestones) { ms in
                    let linkedQuests = vm.effectiveQuests.filter { $0.milestoneId == ms.id }
                    let linkedDone = linkedQuests.filter(\.isCompleted).count

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: ms.status == "completed" ? "checkmark.seal.fill" : (ms.status == "active" ? "figure.walk.motion" : "circle.dashed"))
                                .foregroundStyle(ms.status == "completed" ? .green : (ms.status == "active" ? .teal : .secondary))
                            Text(ms.title)
                                .font(.headline)
                            Spacer()
                            if !linkedQuests.isEmpty {
                                Text("\(linkedDone)/\(linkedQuests.count) quests")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.primary.opacity(0.05), in: Capsule())
                            }
                            Text("\(ms.progress)%")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(ms.status == "completed" ? .green : .teal)
                        }
                        Text(ms.description)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        ProgressView(value: Double(ms.progress), total: 100)
                            .tint(ms.status == "completed" ? .green : .teal)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(.background.secondary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                            )
                    )
                }
            }
        }
    }

    private var scheduledSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Durable Scheduled Check-ins")
                .font(.title3.weight(.bold))

            if vm.state.scheduledCheckins.isEmpty {
                Text("Hold Push-to-Talk and say “Remind me to check in later”—Pi Durable persists it in SQLite across Sprite sleeps.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(vm.state.scheduledCheckins) { item in
                    HStack(spacing: 12) {
                        Image(systemName: item.status == "delivered" ? "bell.badge.fill" : "clock.badge.checkmark.fill")
                            .foregroundStyle(item.status == "delivered" ? .green : .teal)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.label)
                                .font(.subheadline.weight(.semibold))
                            Text(item.scheduledFor)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(item.status.capitalized)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.primary.opacity(0.06), in: Capsule())
                    }
                    .padding(14)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    private var artifactsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Practice Guides & Artifacts")
                .font(.title3.weight(.bold))

            if vm.artifacts.isEmpty {
                Text("Guides, drills, and cheat sheets Pfad writes on your Sprite will appear here.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(vm.artifacts) { artifact in
                    Button {
                        Task { await vm.openArtifact(artifact) }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "doc.text.fill")
                                .font(.title2)
                                .foregroundStyle(.indigo)
                                .frame(width: 40, height: 40)
                                .background(.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(artifact.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text("\(artifact.name) · \(ByteCountFormatter.string(fromByteCount: Int64(artifact.sizeBytes), countStyle: .file))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(.background.secondary)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct QuestPlanRow: View {
    let quest: QuestTodoItem
    let displayIndex: Int
    let canMoveUp: Bool
    let canMoveDown: Bool
    let milestoneTitle: String?
    let screenshotImage: NSImage?
    let isDragging: Bool
    let onSetStatus: (String) -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onOpenShareStudio: () -> Void
    let onOpenArtifact: (String) -> Void

    private var difficultyColor: Color {
        switch quest.difficulty.lowercased() {
        case "gentle": return .teal
        case "stretch": return .indigo
        default: return .blue
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Drag grip + Order number
            VStack(spacing: 4) {
                Image(systemName: "line.3.horizontal")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Text("#\(displayIndex)")
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 26)
            .padding(.top, 4)

            // Status toggle circle
            Button {
                onSetStatus(quest.isCompleted ? "pending" : "completed")
            } label: {
                ZStack {
                    Circle()
                        .fill(quest.isCompleted ? Color.green : (quest.isPartial ? Color.teal.opacity(0.18) : Color.primary.opacity(0.05)))
                        .frame(width: 28, height: 28)
                    Image(systemName: quest.isCompleted ? "checkmark" : (quest.isPartial ? "circle.lefthalf.filled" : ""))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(quest.isCompleted ? .white : .teal)
                }
                .overlay(
                    Circle()
                        .strokeBorder(
                            quest.isCompleted ? Color.green : (quest.isPartial ? Color.teal : Color.secondary.opacity(0.35)),
                            lineWidth: 1.5
                        )
                )
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .contentShape(Circle())
            .padding(.top, 2)
            .help(quest.isCompleted ? "Mark pending" : "Complete quest (+35 XP)")

            // Body
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center, spacing: 8) {
                    Text(quest.title)
                        .font(.headline)
                        .strikethrough(quest.isCompleted, color: .secondary)
                        .foregroundStyle(quest.isCompleted ? .secondary : .primary)

                    Spacer(minLength: 4)

                    if let milestoneTitle, !milestoneTitle.isEmpty {
                        Label(milestoneTitle, systemImage: "flag.fill")
                            .font(.caption2.weight(.medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.primary.opacity(0.06), in: Capsule())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Text(quest.difficulty.capitalized)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(difficultyColor.opacity(0.14), in: Capsule())
                        .foregroundStyle(difficultyColor)
                }

                if !quest.description.isEmpty {
                    Text(quest.description)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                if let note = quest.partialNote, !note.isEmpty {
                    Label(note, systemImage: "leaf.fill")
                        .font(.caption)
                        .foregroundStyle(.teal)
                }

                // Bottom Action Strip
                HStack(spacing: 8) {
                    Menu {
                        Button {
                            onSetStatus("pending")
                        } label: {
                            Label("Pending", systemImage: "circle")
                        }
                        Button {
                            onSetStatus("partial")
                        } label: {
                            Label("Partial Momentum (+20 XP)", systemImage: "circle.lefthalf.filled")
                        }
                        Button {
                            onSetStatus("completed")
                        } label: {
                            Label("Completed (+35 XP)", systemImage: "checkmark.circle.fill")
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(quest.status.capitalized)
                                .font(.caption.weight(.medium))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(.primary.opacity(0.06), in: Capsule())
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()

                    if quest.isCompleted {
                        Button(action: onOpenShareStudio) {
                            Label(
                                quest.screenshot != nil ? "Share Card" : "Screenshot & Share",
                                systemImage: quest.screenshot != nil ? "square.and.arrow.up" : "photo.badge.plus"
                            )
                        }
                        .buttonStyle(.glass)
                        .controlSize(.mini)
                    }

                    if let shot = quest.screenshot {
                        HStack(spacing: 4) {
                            Image(systemName: shot.isStoredInBox ? "shippingbox.fill" : "photo")
                                .font(.caption2)
                            Text(shot.isStoredInBox ? "Box" : "Sprite")
                                .font(.caption2.weight(.semibold))
                        }
                        .foregroundStyle(shot.isStoredInBox ? .green : .secondary)
                    }

                    if let artifact = quest.artifactName, !artifact.isEmpty {
                        Button {
                            onOpenArtifact(artifact)
                        } label: {
                            Label("Guide", systemImage: "doc.text.fill")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.mini)
                    }

                    Spacer()

                    // Reorder Up / Down
                    HStack(spacing: 4) {
                        Button(action: onMoveUp) {
                            Image(systemName: "chevron.up")
                                .font(.caption.weight(.semibold))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.glass)
                        .disabled(!canMoveUp)
                        .help("Move up")

                        Button(action: onMoveDown) {
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.semibold))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.glass)
                        .disabled(!canMoveDown)
                        .help("Move down")

                        Button(action: onEdit) {
                            Image(systemName: "pencil")
                                .font(.caption.weight(.semibold))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.glass)
                        .help("Edit quest")

                        Button(role: .destructive, action: onDelete) {
                            Image(systemName: "trash")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red.opacity(0.85))
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.glass)
                        .help("Delete quest")
                    }
                }
                .padding(.top, 2)
            }

            if let screenshotImage {
                Button(action: onOpenShareStudio) {
                    Image(nsImage: screenshotImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 62, height: 62)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(.green.opacity(0.35), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .help("Open Shareable Card Studio")
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.background.secondary)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            quest.isCompleted ? Color.green.opacity(0.28)
                                : (quest.isPartial ? Color.teal.opacity(0.28) : Color.primary.opacity(0.06)),
                            lineWidth: 1
                        )
                )
        )
        .opacity(isDragging ? 0.55 : 1.0)
    }
}

private struct QuestReorderDropDelegate: DropDelegate {
    let targetQuestId: String
    @Binding var draggedQuestId: String?
    let onReorder: (String, String) -> Void

    func dropEntered(info: DropInfo) {
        guard let dragged = draggedQuestId, dragged != targetQuestId else { return }
        onReorder(dragged, targetQuestId)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggedQuestId = nil
        return true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}
