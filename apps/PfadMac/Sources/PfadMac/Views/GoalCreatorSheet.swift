import SwiftUI

struct ProviderConfigErrorBanner: View {
    let error: ProviderConfigError
    let onOpenSettings: (() -> Void)?
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(error.provider ?? "Provider") needs configuration in Fly.io")
                        .font(.headline)
                    Text(error.message)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                if let manageUrl = error.manageUrl, let url = URL(string: manageUrl) {
                    Link(destination: url) {
                        Label("Configure in Fly.io", systemImage: "arrow.up.right.square")
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.orange)
                    .controlSize(.small)
                }

                if let onOpenSettings {
                    Button("Provider Settings", action: onOpenSettings)
                        .buttonStyle(.glass)
                        .controlSize(.small)
                }
            }
        }
        .padding(16)
        .glassEffect(.regular.tint(.orange.opacity(0.16)), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct GoalCreatorCard: View {
    @Bindable var vm: PfadViewModel
    var isSheet: Bool = false
    var onSuccess: (() -> Void)? = nil

    @State private var goalTitle: String = ""
    @State private var goalDescription: String = ""
    @State private var additionalContext: String = ""

    private let starterGoals: [(title: String, description: String, context: String, icon: String, tint: Color)] = [
        (
            "Learn Jazz Piano",
            "Play classic standards with smooth shell & rootless chord voicings and relaxed swing feel.",
            "Beginner to jazz harmony; want approachable, bite-sized practice quests.",
            "pianokeys.inverse",
            .teal
        ),
        (
            "Run a Half Marathon",
            "Build sustainable aerobic endurance and race-day confidence without burnout or injury.",
            "Currently comfortable with short runs; prefer progressive, flexible quests.",
            "figure.run",
            .orange
        ),
        (
            "Build & Ship an Indie App",
            "Design, build, polish, and launch a focused macOS utility app from concept to first users.",
            "Solo maker; want clear milestone quests covering prototype, polish, and launch.",
            "hammer.fill",
            .indigo
        )
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.title2)
                        .foregroundStyle(.teal)
                        .frame(width: 40, height: 40)
                        .background(.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(isSheet ? "Create a New Goal & Quest Plan" : "Begin Your Goal")
                            .font(.title2.weight(.bold))
                        Text("Our foundation planner breaks your goal into milestones and timeless, ordered quests.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: "cpu")
                            .font(.caption2)
                        Text(vm.activePlannerModel)
                            .font(.caption.monospaced())
                    }
                    .foregroundStyle(.teal)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.teal.opacity(0.12), in: Capsule())
                }

                if let err = vm.planError {
                    ProviderConfigErrorBanner(
                        error: err,
                        onOpenSettings: {
                            vm.showNewGoalSheet = false
                            vm.showSettingsSheet = true
                        },
                        onDismiss: { vm.planError = nil }
                    )
                }

                if vm.isGeneratingPlan {
                    planningLoadingView
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Goal Title")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("e.g. Learn Jazz Piano, Ship an Indie App, Run a Half Marathon…", text: $goalTitle)
                                .textFieldStyle(.plain)
                                .font(.body)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .onSubmit { submitPlan() }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Description (optional)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("What does success look like for you?", text: $goalDescription, axis: .vertical)
                                .textFieldStyle(.plain)
                                .lineLimit(2...4)
                                .font(.callout)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Additional Context (optional)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("Starting level, constraints, tools, or preferred pace…", text: $additionalContext, axis: .vertical)
                                .textFieldStyle(.plain)
                                .lineLimit(1...3)
                                .font(.callout)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        HStack(spacing: 12) {
                            Button {
                                submitPlan()
                            } label: {
                                Label("Generate Quest Plan", systemImage: "wand.and.stars")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 6)
                            }
                            .buttonStyle(.glassProminent)
                            .tint(.teal)
                            .controlSize(.large)
                            .disabled(goalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isGeneratingPlan)

                            Text("Using \(vm.activeProviderName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Spacer()
                        }
                        .padding(.top, 2)
                    }
                }
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.background.secondary)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(.teal.opacity(0.18), lineWidth: 1)
                    )
            )

            if !vm.isGeneratingPlan {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Or start from an inspiring blueprint")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        ForEach(starterGoals, id: \.title) { item in
                            Button {
                                goalTitle = item.title
                                goalDescription = item.description
                                additionalContext = item.context
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Image(systemName: item.icon)
                                        .font(.title3)
                                        .foregroundStyle(item.tint)
                                        .frame(width: 34, height: 34)
                                        .background(item.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                                    Text(item.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)

                                    Text(item.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)

                                    Spacer(minLength: 0)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(.background.secondary)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .strokeBorder(
                                                    goalTitle == item.title ? item.tint.opacity(0.55) : Color.primary.opacity(0.06),
                                                    lineWidth: 1
                                                )
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var planningLoadingView: some View {
        HStack(spacing: 16) {
            ProgressView()
                .controlSize(.regular)
                .tint(.teal)

            VStack(alignment: .leading, spacing: 4) {
                Text("Designing your quest list with \(vm.activePlannerModel)…")
                    .font(.headline)
                Text("Structuring milestones and an ordered, timeless queue of actionable quests for “\(goalTitle.trimmingCharacters(in: .whitespacesAndNewlines))”.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(20)
        .glassEffect(.regular.tint(.teal.opacity(0.14)), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func submitPlan() {
        let trimmed = goalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Task {
            let ok = await vm.generateGoalPlan(
                goalTitle: trimmed,
                goalDescription: goalDescription,
                additionalContext: additionalContext
            )
            if ok {
                onSuccess?()
            }
        }
    }
}

struct GoalCreatorSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("New Goal")
                    .font(.title3.weight(.bold))
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
                    .disabled(vm.isGeneratingPlan)
            }

            ScrollView {
                GoalCreatorCard(vm: vm, isSheet: true) {
                    dismiss()
                }
            }
        }
        .padding(22)
        .frame(width: 660, height: 590)
        .onAppear {
            vm.planError = nil
        }
    }
}
