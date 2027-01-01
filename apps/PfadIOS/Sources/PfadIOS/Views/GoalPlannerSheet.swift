import SwiftUI

struct GoalPlannerCard: View {
    @Bindable var vm: PfadViewModel
    var onPlanCreated: (() -> Void)? = nil

    @State private var goalTitle: String = ""
    @State private var goalDescription: String = ""
    @State private var additionalContext: String = ""
    @State private var showExtraFields: Bool = false

    private let starterGoals: [(title: String, description: String, context: String, icon: String)] = [
        (
            "Learn Jazz Piano",
            "Play classic standards with smooth ii-V-I chord voicings and relaxed swing feel.",
            "Starting from basic major/minor triads; prefer short, focused practice sessions.",
            "pianokeys.inverse"
        ),
        (
            "Run a Half Marathon",
            "Build sustainable aerobic endurance and finish my first 21.1 km feeling strong.",
            "No strict calendar pressure—steady progression without burnout or injury.",
            "figure.run"
        ),
        (
            "Ship an Indie iOS App",
            "Design, build, polish, and publish a focused v1 app to the App Store.",
            "Solo builder balancing evenings and weekends; keep milestones crisp and shippable.",
            "iphone.gen3"
        ),
        (
            "Observational Sketching",
            "Develop confident linework, proportion, and light/shadow studies from life.",
            "Keep exercises approachable with pen or pencil in a pocket sketchbook.",
            "pencil.and.scribble"
        )
    ]

    private var canSubmit: Bool {
        !goalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !vm.isPlanningGoal
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if vm.isPlanningGoal {
                planningProgressCard
            } else {
                formCard
                starterPathsSection
            }
        }
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("START YOUR PATH")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(PfadTheme.gold)

                Text("What are you building toward?")
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)

                Text("Pfad will craft timeless milestones and an ordered quest plan you can edit anytime.")
                    .font(.footnote)
                    .foregroundStyle(PfadTheme.stone)
                    .lineSpacing(2)
            }

            if let error = vm.goalPlanError {
                providerErrorBanner(error)
            }

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("GOAL")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(PfadTheme.stone)

                    TextField("e.g., Launch my first studio album", text: $goalTitle, axis: .vertical)
                        .lineLimit(1...3)
                        .font(.body)
                        .foregroundStyle(PfadTheme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            Color.black.opacity(0.04),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("DESCRIPTION (OPTIONAL)")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(PfadTheme.stone)

                    TextField("What does success look like?", text: $goalDescription, axis: .vertical)
                        .lineLimit(2...4)
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(
                            Color.black.opacity(0.04),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                }

                if showExtraFields || !additionalContext.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ADDITIONAL CONTEXT (OPTIONAL)")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(1.2)
                            .foregroundStyle(PfadTheme.stone)

                        TextField("Background, constraints, tools, or preferences…", text: $additionalContext, axis: .vertical)
                            .lineLimit(2...4)
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(
                                Color.black.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    Button {
                        withAnimation(.spring(duration: 0.28)) {
                            showExtraFields = true
                        }
                    } label: {
                        Label("Add background or constraints", systemImage: "plus.circle")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(PfadTheme.gold)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Planner model pill + settings shortcut
            HStack(spacing: 8) {
                Image(systemName: "wand.and.stars")
                    .font(.caption)
                    .foregroundStyle(PfadTheme.gold)
                Text("Planner · \(vm.activePlannerModel)")
                    .font(.caption)
                    .foregroundStyle(PfadTheme.stone)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
                Button("Change") {
                    vm.showSettingsSheet = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(PfadTheme.gold)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(PfadTheme.gold.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                submitPlan()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text("Create Quest Plan")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            }
            .buttonStyle(.glass)
            .controlSize(.large)
            .disabled(!canSubmit)
        }
        .padding(20)
        .pfadCard(cornerRadius: 24, highlighted: true)
    }

    private var planningProgressCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(PfadTheme.gold.opacity(0.12))
                    .frame(width: 60, height: 60)
                ProgressView()
                    .controlSize(.regular)
                    .tint(PfadTheme.gold)
            }

            VStack(spacing: 6) {
                Text("Crafting your quest plan with \(vm.activePlannerModel)…")
                    .font(.system(.headline, design: .serif, weight: .semibold))
                    .foregroundStyle(PfadTheme.ink)
                    .multilineTextAlignment(.center)

                Text("Designing milestones and timeless quests for “\(goalTitle.trimmingCharacters(in: .whitespacesAndNewlines))”.")
                    .font(.footnote)
                    .foregroundStyle(PfadTheme.stone)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .pfadCard(cornerRadius: 24, highlighted: true)
    }

    private func providerErrorBanner(_ error: ProviderUnavailableInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(error.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PfadTheme.ink)
                Spacer()
                Button {
                    vm.goalPlanError = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PfadTheme.stone)
                }
                .buttonStyle(.plain)
            }

            Text(error.message)
                .font(.caption)
                .foregroundStyle(PfadTheme.stone)
                .lineSpacing(2)

            HStack(spacing: 10) {
                if let urlStr = error.manageUrl, let url = URL(string: urlStr) {
                    Link(destination: url) {
                        Label("Configure in Fly.io", systemImage: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                }

                Button("Model Settings") {
                    vm.showSettingsSheet = true
                }
                .buttonStyle(.glass)
                .controlSize(.small)
            }
        }
        .padding(14)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.28), lineWidth: 0.75)
        )
    }

    private var starterPathsSection: some View {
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
                        withAnimation(.spring(duration: 0.25)) {
                            goalTitle = item.title
                            goalDescription = item.description
                            additionalContext = item.context
                            showExtraFields = true
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.icon)
                                .font(.body.weight(.medium))
                                .foregroundStyle(PfadTheme.gold)
                                .frame(width: 40, height: 40)
                                .background(
                                    PfadTheme.gold.opacity(0.10),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(PfadTheme.ink)
                                Text(item.description)
                                    .font(.caption)
                                    .foregroundStyle(PfadTheme.stone)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }

                            Spacer()

                            Image(systemName: "arrow.up.left")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(PfadTheme.gold.opacity(0.75))
                        }
                        .padding(14)
                        .pfadCard(cornerRadius: 18)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func submitPlan() {
        let trimmed = goalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Haptics.impact(.medium)
        Task {
            let success = await vm.generateGoalPlan(
                title: trimmed,
                description: goalDescription,
                additionalContext: additionalContext
            )
            if success {
                onPlanCreated?()
            }
        }
    }
}

struct GoalPlannerSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                MarbleBackgroundView()

                ScrollView {
                    GoalPlannerCard(vm: vm) {
                        dismiss()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 700)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("New Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(vm.isPlanningGoal)
                }
            }
        }
        .tint(PfadTheme.gold)
    }
}
