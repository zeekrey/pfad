import SwiftUI

struct PushToTalkDock: View {
    @Bindable var vm: PfadViewModel
    @Namespace private var glassNS
    @State private var isPressingPTT = false
    @FocusState private var quickInputFocused: Bool

    var body: some View {
        VStack(spacing: 12) {
            // XP Celebration Toast
            if let toast = vm.xpToast {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.teal)
                    Text(toast)
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .glassEffect(.regular.tint(.teal.opacity(0.22)), in: .capsule)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Live Liquid Glass Coach Overlay (shown on Today & Path when talking/receiving a reply)
            if vm.selectedTab != .checkin && shouldShowCoachCard {
                coachFloatingCard
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Optional Quick Text Input Pill (so users can also type without leaving Today)
            if vm.showQuickTextInput && vm.selectedTab != .checkin {
                quickTextBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Main Floating Liquid Glass Push-to-Talk Bar
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 10) {
                    if vm.recorder.isRecording {
                        Button {
                            isPressingPTT = false
                            vm.cancelPushToTalk()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(width: 42, height: 42)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .circle)
                        .glassEffectID("ptt-cancel", in: glassNS)
                        .help("Cancel recording")
                    } else if vm.selectedTab != .checkin {
                        Button {
                            withAnimation(.spring(duration: 0.3)) {
                                vm.showQuickTextInput.toggle()
                                if vm.showQuickTextInput {
                                    quickInputFocused = true
                                }
                            }
                        } label: {
                            Image(systemName: vm.showQuickTextInput ? "keyboard.chevron.compact.down" : "keyboard")
                                .font(.system(size: 15, weight: .medium))
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(
                            vm.showQuickTextInput
                                ? .regular.tint(.teal.opacity(0.25)).interactive()
                                : .regular.interactive(),
                            in: .circle
                        )
                        .glassEffectID("ptt-keyboard", in: glassNS)
                        .help("Type a quick message to Pfad")
                    }

                    // Primary Push-to-Talk Liquid Glass Capsule
                    pttMainCapsule

                    if vm.live.busy {
                        Button {
                            Task { await vm.abortCurrentRun() }
                        } label: {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.orange)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.tint(.orange.opacity(0.2)).interactive(), in: .circle)
                        .glassEffectID("ptt-stop", in: glassNS)
                        .help("Stop response")
                    } else if !vm.recorder.isRecording && vm.state.goal != nil && vm.selectedTab != .checkin {
                        Button {
                            Task {
                                await vm.sendMessage(
                                    "Today is a low-energy, hard day for me. Please log any partial effort kindly and adapt today's steps to be extra gentle (5–10 minutes max) so I keep momentum without guilt.",
                                    showOverlay: true
                                )
                            }
                        } label: {
                            Label("Hard Day", systemImage: "cloud.sun.fill")
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 14)
                                .frame(height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .glassEffectID("ptt-hardday", in: glassNS)
                        .help("Lower friction for today without breaking momentum")
                    }
                }
            }
            .animation(.spring(duration: 0.35, bounce: 0.2), value: vm.recorder.isRecording)
            .animation(.spring(duration: 0.35, bounce: 0.2), value: vm.isTranscribing)
            .animation(.spring(duration: 0.35, bounce: 0.2), value: vm.live.busy)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 18)
    }

    private var shouldShowCoachCard: Bool {
        vm.showCoachOverlay || vm.isTranscribing || vm.live.busy
    }

    private var pttMainCapsule: some View {
        Group {
            if vm.recorder.isRecording {
                HStack(spacing: 14) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .shadow(color: .red.opacity(0.7), radius: 5)

                    WaveformBarsView(levels: vm.recorder.recentLevels)
                        .frame(width: 108, height: 22)

                    Text(String(format: "%.1fs", vm.recorder.elapsedSeconds))
                        .font(.subheadline.monospacedDigit().weight(.medium))
                        .foregroundStyle(.secondary)

                    Text(isPressingPTT ? "Release to send" : "Tap to send")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 20)
                .frame(height: 52)
                .glassEffect(.regular.tint(.red.opacity(0.28)).interactive(), in: .capsule)
            } else if vm.isTranscribing {
                HStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Transcribing with Deepgram…")
                        .font(.subheadline.weight(.medium))
                }
                .padding(.horizontal, 22)
                .frame(height: 52)
                .glassEffect(.regular.tint(.teal.opacity(0.2)), in: .capsule)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.teal)
                    Text(vm.live.busy ? "Pfad is coaching…" : "Hold to Talk to Pfad")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 24)
                .frame(height: 52)
                .glassEffect(.regular.tint(.teal.opacity(0.22)).interactive(), in: .capsule)
            }
        }
        .glassEffectID("ptt-main", in: glassNS)
        .scaleEffect(isPressingPTT ? 1.03 : 1.0)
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
        .help("Press and hold to talk to Pfad (or click once to start and again to send)")
    }

    private var quickTextBar: some View {
        HStack(spacing: 10) {
            TextField("Ask Pfad anything or log how today went…", text: $vm.draftMessage)
                .textFieldStyle(.plain)
                .focused($quickInputFocused)
                .onSubmit {
                    Task {
                        await vm.sendMessage(showOverlay: true)
                        withAnimation { vm.showQuickTextInput = false }
                    }
                }

            Button {
                Task {
                    await vm.sendMessage(showOverlay: true)
                    withAnimation { vm.showQuickTextInput = false }
                }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(.teal)
            }
            .buttonStyle(.plain)
            .disabled(vm.draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isSending)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .frame(maxWidth: 540)
        .glassEffect(.regular, in: .capsule)
    }

    private var coachFloatingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(.teal)
                Text(vm.live.busy ? "Pfad is updating your path…" : "Pfad")
                    .font(.subheadline.weight(.semibold))

                Spacer()

                if !vm.live.activeTools.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(vm.live.activeTools) { tool in
                            HStack(spacing: 4) {
                                if tool.status != "done" {
                                    ProgressView().controlSize(.mini)
                                } else {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                        .font(.caption2)
                                }
                                Text(prettyCoachTool(tool.name))
                                    .font(.caption2.weight(.medium))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.teal.opacity(0.14), in: Capsule())
                        }
                    }
                }

                Button("Open Chat") {
                    vm.selectedTab = .checkin
                }
                .buttonStyle(.borderless)
                .font(.caption.weight(.medium))
                .foregroundStyle(.teal)

                if !vm.live.busy && !vm.isTranscribing {
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            vm.showCoachOverlay = false
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            if let spoken = vm.lastSpokenTranscript, !spoken.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "waveform")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("“\(spoken)”")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            if vm.isTranscribing {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Listening and transcribing your voice check-in…")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else if vm.live.busy {
                if vm.live.streamingText.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Thinking through your next best step…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ScrollView {
                        Text(LocalizedStringKey(vm.live.streamingText))
                            .font(.callout)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 140)
                }
            } else if let latest = vm.latestAssistantMessage {
                ScrollView {
                    Text(LocalizedStringKey(latest.text))
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 140)
            }
        }
        .padding(16)
        .frame(maxWidth: 620)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct WaveformBarsView: View {
    let levels: [Float]

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                Capsule()
                    .fill(Color.red.opacity(0.85))
                    .frame(width: 3, height: max(4, CGFloat(level) * 22))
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
