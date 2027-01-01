import SwiftUI

/// Unified iOS 26 Liquid Glass bottom dock:
/// Left-aligned navigation menu (Next · Path · Coach) and right-aligned Push-to-Talk mic button.
struct PfadBottomBar: View {
    @Bindable var vm: PfadViewModel
    @Namespace private var glassNS
    @Namespace private var tabSelectionNS
    @State private var isPressingPTT = false

    var body: some View {
        VStack(spacing: 10) {
            // Subtle XP confirmation toast (with one-tap Add Screenshot & Share on quest completion)
            if let toast = vm.xpToast {
                HStack(spacing: 10) {
                    Text(toast)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PfadTheme.ink)
                        .lineLimit(1)

                    if let completedQuest = vm.recentlyCompletedQuestForToast {
                        Button {
                            vm.dismissXPToast()
                            vm.openShareStudio(for: completedQuest)
                        } label: {
                            Label("Add Screenshot & Share", systemImage: "square.and.arrow.up")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(PfadTheme.goldGradient, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Floating standard Liquid Glass Coach card (Next & Path while speaking/receiving reply)
            if vm.selectedTab != .checkin && shouldShowCoachCard {
                coachFloatingCard
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Primary bottom row: Left-aligned Menu (or Cancel while recording) + Persistent Push-to-Talk control
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    if vm.recorder.isRecording {
                        cancelRecordingButton
                    } else if !vm.isTranscribing {
                        navigationTabCapsule
                        Spacer(minLength: 8)
                    }

                    pttControl
                }
            }
            .animation(.spring(duration: 0.34, bounce: 0.18), value: vm.recorder.isRecording)
            .animation(.spring(duration: 0.34, bounce: 0.18), value: vm.isTranscribing)
            .animation(.spring(duration: 0.28, bounce: 0.18), value: vm.selectedTab)
            .onChange(of: vm.recorder.isRecording) { _, isRecording in
                if !isRecording {
                    isPressingPTT = false
                }
            }
            .onChange(of: vm.isTranscribing) { _, isTranscribing in
                if isTranscribing {
                    isPressingPTT = false
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
    }

    private var shouldShowCoachCard: Bool {
        vm.showCoachOverlay || vm.isTranscribing || vm.live.busy
    }

    // MARK: - Left Navigation Tab Capsule

    private var navigationTabCapsule: some View {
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
                .accessibilityLabel(tab.rawValue)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 5)
        .frame(height: 58)
        .glassEffect(.regular, in: .capsule)
        .glassEffectID("nav-capsule", in: glassNS)
    }

    // MARK: - Cancel Recording Button

    private var cancelRecordingButton: some View {
        Button {
            isPressingPTT = false
            vm.cancelPushToTalk()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(PfadTheme.ink)
                .frame(width: 58, height: 58)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .frame(width: 58, height: 58)
        .contentShape(Circle())
        .glassEffect(.regular.interactive(), in: .circle)
        .glassEffectID("nav-capsule", in: glassNS)
        .accessibilityLabel("Cancel recording")
    }

    // MARK: - Persistent Push-to-Talk Control (single concrete ZStack preserves active DragGesture across idle → recording)

    private var pttControl: some View {
        ZStack {
            if vm.recorder.isRecording {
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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.isTranscribing {
                HStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                        .tint(PfadTheme.ink)
                    Text("Transcribing…")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(PfadTheme.ink)
                }
                .padding(.horizontal, 22)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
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
            }
        }
        .frame(
            minWidth: 58,
            maxWidth: (vm.recorder.isRecording || vm.isTranscribing) ? .infinity : 58,
            minHeight: 58,
            maxHeight: 58
        )
        .contentShape(Capsule())
        .glassEffect(.regular.interactive(), in: .capsule)
        .glassEffectID("ptt-button", in: glassNS)
        .scaleEffect((!vm.recorder.isRecording && !vm.isTranscribing && isPressingPTT) ? 1.07 : 1.0)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !vm.isTranscribing else { return }
                    if !isPressingPTT {
                        isPressingPTT = true
                        vm.handlePushToTalkPressDown()
                    }
                }
                .onEnded { _ in
                    guard isPressingPTT else { return }
                    isPressingPTT = false
                    vm.handlePushToTalkRelease()
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(
            vm.recorder.isRecording
                ? "Send voice recording"
                : (vm.isTranscribing ? "Transcribing voice recording" : "Hold to Talk to Pfad")
        )
        .accessibilityHint("Press and hold to speak, or tap once to start and tap again to send")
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
                            .frame(width: 28, height: 28)
                            .contentShape(Circle())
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
    case "set_today_steps", "set_quests": return "Shaping quest plan"
    case "add_quest", "create_quest": return "Adding quest"
    case "update_quest": return "Updating quest"
    case "update_step_status": return "Logging progress"
    case "update_milestones": return "Updating milestones"
    case "create_artifact": return "Writing guide"
    case "schedule_checkin": return "Scheduling check-in"
    case "read_pfad_state": return "Reading path"
    default: return raw
    }
}
