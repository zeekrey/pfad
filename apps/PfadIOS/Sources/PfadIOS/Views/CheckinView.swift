import SwiftUI

struct CheckinView: View {
    @Bindable var vm: PfadViewModel
    @FocusState private var isComposerFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                MarbleBackgroundView()

                VStack(spacing: 0) {
                    if let health = vm.health, vm.hasRestrictedConnectors {
                        ConnectorBannerView(health: health) {
                            Task { await vm.refreshHealthAndSnapshot() }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 8)
                    }

                    if vm.hasCustomInstructions {
                        Button {
                            Haptics.impact(.light)
                            vm.showSettingsSheet = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "person.text.rectangle")
                                    .font(.caption)
                                    .foregroundStyle(PfadTheme.gold)
                                Text("Custom instructions active")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(PfadTheme.ink.opacity(0.85))
                                Spacer()
                                Text("Edit")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(PfadTheme.gold)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .pfadCard(cornerRadius: 14)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 18)
                        .padding(.top, 6)
                    }

                    if let failure = vm.live.runFailure {
                        runFailureBanner(failure)
                            .padding(.horizontal, 18)
                            .padding(.top, 8)
                    }

                    if let err = vm.bannerError {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(.red)
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(PfadTheme.ink)
                            Spacer()
                            Button("Dismiss") { vm.bannerError = nil }
                                .font(.caption.weight(.medium))
                                .foregroundStyle(PfadTheme.stone)
                        }
                        .padding(12)
                        .pfadCard(cornerRadius: 16)
                        .padding(.horizontal, 18)
                        .padding(.top, 8)
                    }

                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 14) {
                                if vm.messages.isEmpty && !vm.live.busy {
                                    VStack(spacing: 10) {
                                        Text("Coach")
                                            .font(.system(.title2, design: .serif, weight: .semibold))
                                            .foregroundStyle(PfadTheme.ink)
                                        Text("Hold the microphone to speak, or type a message below.")
                                            .font(.subheadline)
                                            .foregroundStyle(PfadTheme.stone)
                                            .multilineTextAlignment(.center)
                                            .frame(maxWidth: 280)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 72)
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
                            .padding(.horizontal, 18)
                            .padding(.top, 12)
                            .padding(.bottom, 20)
                            .frame(maxWidth: 760, alignment: .leading)
                            .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .scrollEdgeEffectStyle(.soft, for: .all)
                        .onChange(of: vm.messages.count) { _, _ in
                            if let lastId = vm.messages.last?.id {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    proxy.scrollTo(lastId, anchor: .bottom)
                                }
                            }
                        }
                        .onChange(of: vm.live.busy) { _, busy in
                            if busy {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    proxy.scrollTo("live-stream", anchor: .bottom)
                                }
                            }
                        }
                        .onChange(of: vm.live.streamingText) { _, _ in
                            if vm.live.busy {
                                proxy.scrollTo("live-stream", anchor: .bottom)
                            }
                        }
                    }

                    composerBar
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Haptics.impact(.light)
                        vm.showSettingsSheet = true
                    } label: {
                        Image(systemName: "person.text.rectangle")
                            .font(.subheadline)
                            .foregroundStyle(vm.hasCustomInstructions ? PfadTheme.gold : PfadTheme.stone)
                    }
                    .accessibilityLabel("Custom Instructions")
                }

                ToolbarItem(placement: .principal) {
                    Text("Coach")
                        .font(.system(.headline, design: .serif, weight: .semibold))
                        .foregroundStyle(PfadTheme.ink)
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    if vm.live.busy {
                        Button {
                            Task { await vm.abortCurrentRun() }
                        } label: {
                            Image(systemName: "stop.circle")
                                .foregroundStyle(PfadTheme.ink)
                        }
                        .accessibilityLabel("Stop response")
                    }

                    SettingsToolbarButton(status: vm.connectionStatus) {
                        vm.showSettingsSheet = true
                    }
                }
            }
            .onChange(of: isComposerFocused) { _, focused in
                vm.isChatComposerFocused = focused
            }
            .onDisappear {
                vm.isChatComposerFocused = false
            }
        }
    }

    private var hasDraftText: Bool {
        !vm.draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var composerBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Message Pfad…", text: $vm.draftMessage, axis: .vertical)
                .lineLimit(1...4)
                .focused($isComposerFocused)
                .foregroundStyle(PfadTheme.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(minHeight: 46)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 23, style: .continuous))
                .submitLabel(.send)
                .onSubmit {
                    Task { await vm.sendMessage(showOverlay: false) }
                }

            if hasDraftText {
                Button {
                    isComposerFocused = false
                    Task { await vm.sendMessage(showOverlay: false) }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(PfadTheme.ink)
                        .frame(width: 46, height: 46)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .frame(width: 46, height: 46)
                .contentShape(Circle())
                .glassEffect(.regular.interactive(), in: .circle)
                .disabled(vm.isSending || vm.live.busy)
                .accessibilityLabel("Send message")
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.22), value: hasDraftText)
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, isComposerFocused ? 10 : 80)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
    }

    private func runFailureBanner(_ failure: RunFailureDTO) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(PfadTheme.gold)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text("Last run ended: \(failure.reason)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PfadTheme.ink)
                if let detail = failure.detail, !detail.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(PfadTheme.stone)
                        .textSelection(.enabled)
                }
            }
            Spacer()
        }
        .padding(12)
        .pfadCard(cornerRadius: 16)
    }
}

private struct ChatBubbleView: View {
    let message: ChatMessageDTO

    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 48) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if let tools = message.toolNames, !tools.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(tools, id: \.self) { name in
                                Text(prettyCoachTool(name))
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(PfadTheme.gold)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(PfadTheme.gold.opacity(0.10), in: Capsule())
                            }
                        }
                    }
                }

                if isUser {
                    Text(LocalizedStringKey(message.text))
                        .textSelection(.enabled)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(PfadTheme.ink)
                        )
                        .foregroundStyle(.white)
                } else {
                    Text(LocalizedStringKey(message.text))
                        .textSelection(.enabled)
                        .foregroundStyle(PfadTheme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .pfadCard(cornerRadius: 20)
                }
            }

            if !isUser { Spacer(minLength: 48) }
        }
    }
}

private struct LiveResponseBubbleView: View {
    let live: LiveSnapshotDTO

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                if !live.activeTools.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(live.activeTools) { tool in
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
                                .background(PfadTheme.gold.opacity(0.10), in: Capsule())
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    if live.streamingText.isEmpty {
                        ProgressView().controlSize(.small)
                        Text("Thinking…")
                            .font(.subheadline)
                            .foregroundStyle(PfadTheme.stone)
                    } else {
                        Text(LocalizedStringKey(live.streamingText))
                            .foregroundStyle(PfadTheme.ink)
                            .textSelection(.enabled)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .pfadCard(cornerRadius: 20)
            }
            Spacer(minLength: 48)
        }
    }
}
