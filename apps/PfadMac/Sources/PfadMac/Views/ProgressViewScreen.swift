import SwiftUI

struct ProgressViewScreen: View {
    @Bindable var vm: PfadViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let goal = vm.state.goal {
                    goalCard(goal)
                } else {
                    emptyCard
                }

                momentumGrid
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
        .navigationTitle("Path & Milestones")
    }

    private func goalCard(_ goal: GoalState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("ACTIVE PATH")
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
            }

            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: goal.xpFraction)
                    .tint(.teal)
                HStack {
                    Text("\(goal.xp) / \(goal.nextLevelXp) XP toward Level \(goal.level + 1)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let energy = vm.state.momentum.energyLevel {
                        Text("Recent energy: \(energy.capitalized)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("No Path Set Yet")
                .font(.title2.weight(.bold))
            Text("Hold the Push-to-Talk button below or head to Today to tell Pfad what you're working toward.")
                .foregroundStyle(.secondary)
            Button("Go to Today") { vm.selectedTab = .today }
                .buttonStyle(.glassProminent)
                .tint(.teal)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var momentumGrid: some View {
        HStack(spacing: 14) {
            statTile(title: "Active Days", value: "\(vm.state.momentum.activeDays)", icon: "flame.fill", tint: .orange)
            statTile(title: "Steps Done", value: "\(vm.state.momentum.completedSteps)", icon: "checkmark.circle.fill", tint: .green)
            statTile(title: "Partial Wins", value: "\(vm.state.momentum.partialSteps)", icon: "circle.lefthalf.filled", tint: .teal)
            statTile(title: "Practice Guides", value: "\(vm.artifacts.count)", icon: "doc.richtext.fill", tint: .indigo)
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

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Milestones")
                .font(.title3.weight(.bold))

            if vm.state.milestones.isEmpty {
                Text("Milestones appear once you set a goal with Pfad.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(vm.state.milestones) { ms in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: ms.status == "completed" ? "checkmark.seal.fill" : (ms.status == "active" ? "figure.walk.motion" : "circle.dashed"))
                                .foregroundStyle(ms.status == "completed" ? .green : (ms.status == "active" ? .teal : .secondary))
                            Text(ms.title)
                                .font(.headline)
                            Spacer()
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
                Text("Hold Push-to-Talk and say “Remind me to check in tomorrow morning”—Pi Durable persists it in SQLite across Sprite sleeps.")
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
