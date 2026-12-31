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

                // Distant ridge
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

                // Mid ridge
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

                // Glowing Pfad trail winding toward the horizon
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
    @State private var customGoalInput = ""

    private let starterGoals: [(title: String, subtitle: String, icon: String, tint: Color, prompt: String)] = [
        (
            "Learn Jazz Piano",
            "Smooth voicings & standards in 90 days",
            "pianokeys.inverse",
            .teal,
            "I want to learn jazz piano from scratch—playing basic standards with smooth chord voicings in 3 months. Please set my goal, milestones, today's first gentle steps, and a short starter chord guide."
        ),
        (
            "Run a Half Marathon",
            "12-week sustainable endurance build",
            "figure.run",
            .orange,
            "I want to train for my first half marathon over the next 12 weeks without burning out. Please set my goal, milestones, today's first steps, and a beginner pacing guide."
        ),
        (
            "Daily Sketching Habit",
            "Calm 15-minute observational drawing",
            "pencil.and.scribble",
            .indigo,
            "I want to build a calm 15-minute daily sketching habit to improve observational drawing. Please set my goal, milestones, today's steps, and a starter warm-up drill."
        )
    ]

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

                    if vm.state.goal == nil && vm.state.todaySteps.isEmpty {
                        onboardingSection
                    } else {
                        todayTasksSection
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
                // Current Level Ring (always visible on primary screen!)
                LevelProgressRing(goal: vm.state.goal)

                VStack(alignment: .leading, spacing: 8) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.2)
                        .foregroundStyle(.white.opacity(0.78))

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
                        Text("Find Your Path")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Hold the microphone below and tell Pfad what you're working toward—it will shape 1–3 calm steps for today.")
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.86))
                            .frame(maxWidth: 520, alignment: .leading)
                    }

                    // Momentum Glass Capsules
                    HStack(spacing: 10) {
                        heroMetricPill(
                            icon: "flame.fill",
                            text: "\(vm.state.momentum.activeDays) Active \(vm.state.momentum.activeDays == 1 ? "Day" : "Days")"
                        )
                        heroMetricPill(
                            icon: "checkmark.circle.fill",
                            text: "\(vm.state.momentum.completedSteps) Completed"
                        )
                        if vm.state.momentum.partialSteps > 0 {
                            heroMetricPill(
                                icon: "circle.lefthalf.filled",
                                text: "\(vm.state.momentum.partialSteps) Partial Wins"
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

    private var onboardingSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Start a Goal")
                    .font(.title2.weight(.bold))

                HStack(spacing: 10) {
                    TextField("What long-term goal would you love to build toward?", text: $customGoalInput)
                        .textFieldStyle(.plain)
                        .font(.body)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onSubmit { submitCustomGoal() }

                    Button("Begin Path") { submitCustomGoal() }
                        .buttonStyle(.glassProminent)
                        .tint(.teal)
                        .controlSize(.large)
                        .disabled(customGoalInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.live.busy)
                }
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.background.secondary)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                    )
            )

            VStack(alignment: .leading, spacing: 12) {
                Text("Or choose an inspiring starter path")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 14) {
                    ForEach(starterGoals, id: \.title) { item in
                        Button {
                            Task { await vm.sendMessage(item.prompt, showOverlay: true) }
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                Image(systemName: item.icon)
                                    .font(.title2)
                                    .foregroundStyle(item.tint)
                                    .frame(width: 40, height: 40)
                                    .background(item.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                Text(item.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                Text(item.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)

                                Spacer(minLength: 0)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(.background.secondary)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .strokeBorder(.primary.opacity(0.06), lineWidth: 1)
                                    )
                            )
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
        let prompt = "My long-term goal is: \(trimmed). Please set this goal with 3-4 realistic milestones, give me 1-3 approachable steps for today, and create a brief starter guide artifact if helpful."
        Task { await vm.sendMessage(prompt, showOverlay: true) }
    }

    private var todayTasksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Steps")
                        .font(.title2.weight(.bold))
                    Text("Just 1–3 focused moves. Partial progress always counts.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if !vm.state.todaySteps.isEmpty {
                    let ratio = "\(vm.completedTodayCount) / \(vm.state.todaySteps.count) done"
                    Text(ratio)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.teal)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(.teal.opacity(0.12), in: Capsule())
                }
            }

            if vm.state.todaySteps.isEmpty {
                HStack(spacing: 14) {
                    Image(systemName: "sun.max.fill")
                        .font(.title2)
                        .foregroundStyle(.teal)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Ready for today's focus?")
                            .font(.headline)
                        Text("Hold the microphone below or click Generate to get 1–3 calm steps tailored to your energy.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Generate Steps") {
                        Task {
                            await vm.sendMessage("Please give me 1–3 clear, focused steps for today aligned with my active milestone.", showOverlay: true)
                        }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.teal)
                }
                .padding(20)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                VStack(spacing: 12) {
                    ForEach(vm.state.todaySteps) { step in
                        ModernStepCard(
                            step: step,
                            onToggleComplete: {
                                Task { await vm.toggleStep(step) }
                            },
                            onLogPartial: {
                                Task { await vm.toggleStep(step, targetStatus: "partial", note: "Showed up and made partial progress") }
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

    private func horizonCard(_ milestone: MilestoneItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("CURRENT MILESTONE", systemImage: "flag.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.teal)
                Spacer()
                Button("View Full Path") {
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

private struct ModernStepCard: View {
    let step: TodayStepItem
    let onToggleComplete: () -> Void
    let onLogPartial: () -> Void
    let onOpenArtifact: (String) -> Void

    private var isDone: Bool { step.status == "completed" }
    private var isPartial: Bool { step.status == "partial" }

    private var difficultyColor: Color {
        switch step.difficulty {
        case "gentle": return .teal
        case "stretch": return .indigo
        default: return .blue
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Satisfying Tactile Complete Button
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
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
            .help(isDone ? "Mark pending" : "Complete step (+35 XP)")

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    Text(step.title)
                        .font(.headline)
                        .strikethrough(isDone, color: .secondary)
                        .foregroundStyle(isDone ? .secondary : .primary)

                    Spacer()

                    Text(step.difficulty.capitalized)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(difficultyColor.opacity(0.14), in: Capsule())
                        .foregroundStyle(difficultyColor)

                    Label("\(step.durationMinutes) min", systemImage: "clock")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Text(step.description)
                    .font(.body)
                    .foregroundStyle(.secondary)

                if let note = step.partialNote, !note.isEmpty {
                    Label(note, systemImage: "leaf.fill")
                        .font(.caption)
                        .foregroundStyle(.teal)
                }

                HStack(spacing: 10) {
                    if let artifact = step.artifactName, !artifact.isEmpty {
                        Button {
                            onOpenArtifact(artifact)
                        } label: {
                            Label("Open Guide", systemImage: "doc.text.fill")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    }

                    if step.status == "pending" {
                        Button {
                            onLogPartial()
                        } label: {
                            Label("Log Partial (+20 XP)", systemImage: "circle.lefthalf.filled")
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    } else if isDone {
                        Label("Completed · +35 XP", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    } else if isPartial {
                        Label("Partial Win · +20 XP", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.teal)
                    }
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
                            isDone ? Color.green.opacity(0.35) : (isPartial ? Color.teal.opacity(0.30) : Color.primary.opacity(0.06)),
                            lineWidth: 1
                        )
                )
        )
    }
}
