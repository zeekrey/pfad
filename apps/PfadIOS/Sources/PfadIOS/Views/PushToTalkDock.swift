import SwiftUI

/// Unified iOS 26 Liquid Glass bottom dock:
/// Left-aligned navigation menu (Today · Path · Coach) and right-aligned Push-to-Talk mic button.
struct PfadBottomBar: View {
    @Bindable var vm: PfadViewModel
    @Namespace private var glassNS
    @Namespace private var tabSelectionNS
    @State private var isPressingPTT = false

    var body: some View {
        VStack(spacing: 10) {
            // Subtle XP confirmation toast
            if let toast = vm.xpToast {
                Text(toast)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PfadTheme.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .glassEffect(.regular, in: .capsule)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Floating standard Liquid Glass Coach card (Today & Path while speaking/receiving reply)
            if vm.selectedTab != .checkin && shouldShowCoachCard {
                coachFloatingCard
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Primary bottom row: Left-aligned Menu + Right-aligned Push-to-Talk button
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    if vm.recorder.isRecording {
                        recordingRow
                    } else if vm.isTranscribing {
                        transcribingRow
                    } else {
                        idleRow
                    }
                }
            }
            .animation(.spring(duration: 0.34, bounce: 0.18), value: vm.recorder.isRecording)
            .animation(.spring(duration: 0.34, bounce: 0.18), value: vm.isTranscribing)
            .animation(.spring(duration: 0.28, bounce: 0.18), value: vm.selectedTab)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
    }

    private var shouldShowCoachCard: Bool {
        vm.showCoachOverlay || vm.isTranscribing || vm.live.busy
    }

    // MARK: - Idle Row (Left Menu + Right Push-to-Talk)

    @ViewBuilder
    private var idleRow: some View {
        // Left-aligned Liquid Glass Tab Capsule
        HStack(spacing: 2) {
            ForEach(PfadTab.allCases) { tab in
                let isSelected = vm.selectedTab == tab
                Button {
                    if vm.selectedTab != tab {
                        Haptics.impact(.light)
                        withAnimation(.spring(duration: 0.28, bounce: 0.18)) {
                            vm.selectedTab = tab
                        }
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                    }
                    .foregroundStyle(isSelected ? PfadTheme.ink : PfadTheme.stone)
                    .frame(minWidth: 68, minHeight: 48)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(Color.black.opacity(0.08))
                                .matchedGeometryEffect(id: "active-tab-pill", in: tabSelectionNS)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(tab.rawValue)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
            }
        }
        .padding(.horizontal, 5)
        .frame(height: 58)
        .glassEffect(.regular, in: .capsule)
        .glassEffectID("nav-capsule", in: glassNS)

        Spacer(minLength: 8)

        // Right-aligned standard Liquid Glass Push-to-Talk button
        ZStack {
            if vm.live.busy {
                ProgressView()
                    .controlSize(.small)
                    .tint(PfadTheme.ink)
            } else {
                Image(systemName: "mic.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(PfadTheme.ink)
            }
        }
        .frame(width: 58, height: 58)
        .glassEffect(.regular.interactive(), in: .circle)
        .glassEffectID("ptt-button", in: glassNS)
        .scaleEffect(isPressingPTT ? 1.07 : 1.0)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressingPTT {
                        isPressingPTT = true
                        vm.handlePushToTalkPressDown()
                    }
                }
                .onEnded { _ in
                    isPressingPTT = false
                    vm.handlePushToTalkRelease()
                }
        )
        .accessibilityLabel("Hold to Talk to Pfad")
        .accessibilityHint("Press and hold to speak, or tap once to start and tap again to send")
    }

    // MARK: - Recording Row

    @ViewBuilder
    private var recordingRow: some View {
        Button {
            isPressingPTT = false
            vm.cancelPushToTalk()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(PfadTheme.ink)
                .frame(width: 58, height: 58)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .glassEffectID("nav-capsule", in: glassNS)
        .accessibilityLabel("Cancel recording")

        HStack(spacing: 12) {
            Circle()
                .fill(Color.red)
                .frame(width: 9, height: 9)

            WaveformBarsView(levels: vm.recorder.recentLevels)
                .frame(height: 22)

            Spacer(minLength: 4)

            Text(String(format: "%.1fs", vm.recorder.elapsedSeconds))
                .font(.footnote.monospacedDigit().weight(.medium))
                .foregroundStyle(PfadTheme.stone)

            Text(isPressingPTT ? "Release" : "Tap to send")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PfadTheme.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
        .frame(height: 58)
        .glassEffect(.regular.interactive(), in: .capsule)
        .glassEffectID("ptt-button", in: glassNS)
        .contentShape(Capsule())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressingPTT {
                        isPressingPTT = true
                        vm.handlePushToTalkPressDown()
                    }
                }
                .onEnded { _ in
                    isPressingPTT = false
                    vm.handlePushToTalkRelease()
                }
        )
    }

    // MARK: - Transcribing Row

    @ViewBuilder
    private var transcribingRow: some View {
        HStack(spacing: 10) {
            ProgressView()
                .controlSize(.small)
                .tint(PfadTheme.ink)
            Text("Transcribing…")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(PfadTheme.ink)
        }
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity)
        .frame(height: 58)
        .glassEffect(.regular, in: .capsule)
        .glassEffectID("ptt-button", in: glassNS)
    }

    // MARK: - Floating Coach Card

    private var coachFloatingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(vm.live.busy ? "Updating path…" : "Pfad")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PfadTheme.ink)

                Spacer()

                if vm.live.busy {
                    Button {
                        Task { await vm.abortCurrentRun() }
                    } label: {
                        Text("Stop")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PfadTheme.stone)
                    }
                    .buttonStyle(.borderless)
                }

                Button("Open Coach") {
                    vm.selectedTab = .checkin
                }
                .buttonStyle(.borderless)
                .font(.caption.weight(.semibold))
                .foregroundStyle(PfadTheme.gold)

                if !vm.live.busy && !vm.isTranscribing {
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            vm.showCoachOverlay = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PfadTheme.stone)
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss")
                }
            }

            if !vm.live.activeTools.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(vm.live.activeTools) { tool in
                            HStack(spacing: 5) {
                                if tool.status != "done" {
                                    ProgressView().controlSize(.mini)
                                } else {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(PfadTheme.gold)
                                }
                                Text(prettyCoachTool(tool.name))
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(PfadTheme.stone)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.05), in: Capsule())
                        }
                    }
                }
            }

            if let spoken = vm.lastSpokenTranscript, !spoken.isEmpty {
                Text("“\(spoken)”")
                    .font(.caption)
                    .foregroundStyle(PfadTheme.stone)
                    .lineLimit(2)
            }

            if vm.isTranscribing {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Listening…")
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.stone)
                }
            } else if vm.live.busy {
                if vm.live.streamingText.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Thinking…")
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.stone)
                    }
                } else {
                    ScrollView {
                        Text(LocalizedStringKey(vm.live.streamingText))
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 140)
                }
            } else if let latest = vm.latestAssistantMessage {
                ScrollView {
                    Text(LocalizedStringKey(latest.text))
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 140)
            }
        }
        .padding(16)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct WaveformBarsView: View {
    let levels: [Float]

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                Capsule()
                    .fill(PfadTheme.ink.opacity(0.75))
                    .frame(width: 2.5, height: max(4, CGFloat(level) * 20))
                    .animation(.easeOut(duration: 0.08), value: level)
            }
        }
    }
}

func prettyCoachTool(_ raw: String) -> String {
    switch raw {
    case "set_goal": return "Setting goal"
    case "set_today_steps": return "Shaping today's steps"
    case "update_step_status": return "Logging progress"
    case "update_milestones": return "Updating milestones"
    case "create_artifact": return "Writing guide"
    case "schedule_checkin": return "Scheduling check-in"
    case "read_pfad_state": return "Reading path"
    default: return raw
    }
}
