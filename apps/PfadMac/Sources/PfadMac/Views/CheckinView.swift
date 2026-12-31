import SwiftUI

struct CheckinView: View {
    @Bindable var vm: PfadViewModel

    private let quickPrompts = [
        "I had a hard day — scale today's steps down",
        "I finished today's step!",
        "Create a short practice guide for today",
        "Schedule a check-in reminder in 10 minutes"
    ]

    var body: some View {
        VStack(spacing: 0) {
            if let health = vm.health, (vm.openrouterRestricted || vm.deepgramRestricted) {
                ConnectorBannerView(health: health) {
                    Task { await vm.refreshHealthAndSnapshot() }
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)
            }

            if let failure = vm.live.runFailure {
                runFailureBanner(failure)
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        if vm.messages.isEmpty && !vm.live.busy {
                            VStack(spacing: 12) {
                                Image(systemName: "waveform.and.mic")
                                    .font(.system(size: 38))
                                    .foregroundStyle(.teal)
                                Text("Talk or Type with Pfad")
                                    .font(.title3.weight(.bold))
                                Text("Hold the Push-to-Talk button below to speak naturally, or type a message here.")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: 420)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 64)
                        }

                        ForEach(vm.messages) { msg in
                            ChatBubbleView(message: msg)
                                .id(msg.id)
                        }

                        if vm.live.busy {
                            LiveResponseBubbleView(live: vm.live)
                                .id("live-stream")
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 860, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .scrollEdgeEffectStyle(.soft, for: .all)
                .onChange(of: vm.messages.count) { _, _ in
                    if let lastId = vm.messages.last?.id {
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo(lastId, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: vm.live.streamingText) { _, _ in
                    if vm.live.busy {
                        proxy.scrollTo("live-stream", anchor: .bottom)
                    }
                }
            }

            composerArea
                .padding(.bottom, 86) // leaves clean breathing room for the floating Liquid Glass Push-to-Talk dock
        }
        .navigationTitle("Coach")
    }

    private func runFailureBanner(_ failure: RunFailureDTO) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "bolt.slash.fill")
                .foregroundStyle(.orange)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text("Last run ended: \(failure.reason)")
                    .font(.subheadline.weight(.semibold))
                if let detail = failure.detail, !detail.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            Spacer()
        }
        .padding(14)
        .glassEffect(.regular.tint(.orange.opacity(0.14)), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var composerArea: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickPrompts, id: \.self) { prompt in
                        Button(prompt) {
                            Task { await vm.sendMessage(prompt, showOverlay: false) }
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                        .disabled(vm.live.busy)
                    }
                }
                .padding(.horizontal, 24)
            }

            HStack(spacing: 10) {
                TextField("Type a check-in or ask Pfad to reshape today…", text: $vm.draftMessage, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...4)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .onSubmit {
                        Task { await vm.sendMessage(showOverlay: false) }
                    }

                Button {
                    Task { await vm.sendMessage(showOverlay: false) }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 38, height: 38)
                }
                .buttonStyle(.glassProminent)
                .tint(.teal)
                .disabled(vm.draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isSending || vm.live.busy)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: 860)
            .frame(maxWidth: .infinity)
        }
        .padding(.top, 8)
    }
}

private struct ChatBubbleView: View {
    let message: ChatMessageDTO

    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 80) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if let tools = message.toolNames, !tools.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(tools, id: \.self) { name in
                            Label(prettyCoachTool(name), systemImage: "wand.and.stars")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(.teal.opacity(0.12), in: Capsule())
                                .foregroundStyle(.teal)
                        }
                    }
                }

                Text(LocalizedStringKey(message.text))
                    .textSelection(.enabled)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isUser ? AnyShapeStyle(Color.teal) : AnyShapeStyle(.background.secondary))
                    )
                    .foregroundStyle(isUser ? Color.white : Color.primary)
            }

            if !isUser { Spacer(minLength: 80) }
        }
    }
}

private struct LiveResponseBubbleView: View {
    let live: LiveSnapshotDTO

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                if !live.activeTools.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(live.activeTools) { tool in
                            HStack(spacing: 5) {
                                if tool.status != "done" {
                                    ProgressView().controlSize(.mini)
                                } else {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                        .font(.caption2)
                                }
                                Text(prettyCoachTool(tool.name))
                                    .font(.caption2.weight(.semibold))
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(.teal.opacity(0.12), in: Capsule())
                        }
                    }
                }

                HStack(spacing: 8) {
                    if live.streamingText.isEmpty {
                        ProgressView().controlSize(.small)
                        Text("Pfad is thinking…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(LocalizedStringKey(live.streamingText))
                            .textSelection(.enabled)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.background.secondary)
                )
            }
            Spacer(minLength: 80)
        }
    }
}
