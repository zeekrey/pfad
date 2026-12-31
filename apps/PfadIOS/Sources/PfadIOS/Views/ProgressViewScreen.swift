import SwiftUI

struct ProgressViewScreen: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var isCompact: Bool { sizeClass == .compact }

    var body: some View {
        NavigationStack {
            ZStack {
                MarbleBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Path")
                            .font(.system(size: isCompact ? 32 : 40, weight: .semibold, design: .serif))
                            .foregroundStyle(PfadTheme.ink)

                        if let goal = vm.state.goal {
                            goalCard(goal)
                        } else {
                            emptyCard
                        }

                        milestonesSection

                        if !vm.state.scheduledCheckins.isEmpty {
                            scheduledSection
                        }

                        artifactsSection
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

    private func goalCard(_ goal: GoalState) -> some View {
        VStack(alignment: .leading, spacing: 14) {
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
                    if vm.state.momentum.completedSteps > 0 {
                        Text("\(vm.state.momentum.completedSteps) steps completed")
                            .font(.caption)
                            .foregroundStyle(PfadTheme.stone)
                    }
                }
            }
        }
        .padding(20)
        .pfadCard(cornerRadius: 24, highlighted: true)
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("No active path")
                .font(.headline)
                .foregroundStyle(PfadTheme.ink)
            Text("Set a goal on Today or speak to Pfad to build your milestones.")
                .font(.subheadline)
                .foregroundStyle(PfadTheme.stone)
            Button("Go to Today") { vm.selectedTab = .today }
                .buttonStyle(.glass)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pfadCard(cornerRadius: 22)
    }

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

                        Text(ms.description)
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.stone)
                            .lineSpacing(2)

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
