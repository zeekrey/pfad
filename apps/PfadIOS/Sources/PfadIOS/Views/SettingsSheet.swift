import SwiftUI
import WebKit

struct SettingsSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = ""
    @State private var tokenInput: String = ""
    @State private var instructionsInput: String = ""
    @State private var showResetConfirmation: Bool = false

    private var instructionsDirty: Bool {
        instructionsInput != vm.state.customInstructions
    }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Feature 1: Model Provider Selection
                Section {
                    ForEach(vm.effectiveProviders) { provider in
                        providerRow(provider)
                    }
                } header: {
                    Text("Model Provider")
                } footer: {
                    Text("Provider connections and credentials are managed securely in Fly.io for your Sprite.")
                }

                // MARK: - Feature 3: Custom Instructions
                Section {
                    ZStack(alignment: .topLeading) {
                        if instructionsInput.isEmpty {
                            Text("Your name, background, preferences, constraints, or anything Pfad should remember…")
                                .font(.subheadline)
                                .foregroundStyle(.secondary.opacity(0.75))
                                .padding(.top, 8)
                                .padding(.leading, 4)
                                .allowsHitTesting(false)
                        }

                        TextEditor(text: $instructionsInput)
                            .font(.subheadline)
                            .frame(minHeight: 112)
                    }

                    HStack {
                        Button {
                            Task {
                                await vm.saveCustomInstructions(instructionsInput)
                            }
                        } label: {
                            if vm.isSavingInstructions {
                                HStack(spacing: 8) {
                                    ProgressView().controlSize(.small)
                                    Text("Saving…")
                                }
                            } else {
                                Label("Save Instructions", systemImage: "checkmark.circle")
                                    .fontWeight(.semibold)
                            }
                        }
                        .foregroundStyle(instructionsDirty ? PfadTheme.gold : Color.secondary)
                        .disabled(vm.isSavingInstructions || !instructionsDirty)

                        Spacer()

                        if vm.showInstructionsSavedBadge {
                            Label("Saved", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(PfadTheme.gold)
                                .transition(.opacity.combined(with: .scale))
                        }
                    }
                } header: {
                    Text("Custom Instructions")
                } footer: {
                    Text("Shared with your goal planner and daily coaching agent across sessions.")
                }

                // MARK: - Sprite Connection
                Section {
                    TextField("Sprite URL", text: $urlInput)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.URL)

                    SecureField("Sprites Bearer Token", text: $tokenInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button {
                        vm.saveSettings(url: urlInput, token: tokenInput)
                        Haptics.notify(.success)
                    } label: {
                        Label("Save & Reconnect", systemImage: "bolt.horizontal")
                            .fontWeight(.semibold)
                    }

                    Button {
                        Task { await vm.refreshHealthAndSnapshot() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                } header: {
                    Text("Sprite Connection")
                } footer: {
                    Text("Stored securely in the iOS Keychain.")
                }

                // MARK: - Diagnostics
                Section("Diagnostics") {
                    LabeledContent("Status") {
                        HStack(spacing: 6) {
                            Circle().fill(vm.connectionStatus.color).frame(width: 8, height: 8)
                            Text(vm.connectionStatus.label)
                        }
                    }

                    LabeledContent("Active Provider") {
                        Text(vm.currentProvider?.name ?? vm.selectedProviderId.capitalized)
                    }

                    LabeledContent("Planner Model") {
                        Text(vm.activePlannerModel)
                            .font(.caption.monospaced())
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    LabeledContent("Daily Agent Model") {
                        Text(vm.activeAgentModel)
                            .font(.caption.monospaced())
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    if let health = vm.health {
                        LabeledContent("Sprite") { Text(health.sprite) }
                        LabeledContent("SQLite") {
                            Text(health.sqlitePath)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.head)
                        }
                        connectorRow(health.connectors.openrouter)
                        connectorRow(health.connectors.deepgram)
                        if let openai = health.connectors.openai {
                            connectorRow(openai)
                        }
                        if let anthropic = health.connectors.anthropic {
                            connectorRow(anthropic)
                        }
                        if let box = health.connectors.box {
                            connectorRow(box)
                        }
                    }
                }

                // MARK: - Session
                Section("Session") {
                    Button("Reset Coaching Conversation", role: .destructive) {
                        showResetConfirmation = true
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert(
                vm.providerAlert?.title ?? "Provider Unavailable",
                isPresented: Binding(
                    get: { vm.providerAlert != nil },
                    set: { isPresented in
                        if !isPresented { vm.providerAlert = nil }
                    }
                )
            ) {
                if let urlStr = vm.providerAlert?.manageUrl, let url = URL(string: urlStr) {
                    Link("Open Fly.io", destination: url)
                }
                Button("OK", role: .cancel) {
                    vm.providerAlert = nil
                }
            } message: {
                Text(vm.providerAlert?.message ?? "Configure this provider in Fly.io to enable it.")
            }
            .confirmationDialog(
                "Reset coaching conversation?",
                isPresented: $showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset Conversation", role: .destructive) {
                    Task { await vm.resetConversation() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This clears your current chat history with Pfad on the Sprite.")
            }
            .onAppear {
                urlInput = vm.spriteURL
                tokenInput = vm.bearerToken
                instructionsInput = vm.state.customInstructions
            }
            .onChange(of: vm.state.customInstructions) { _, updated in
                if !instructionsDirty {
                    instructionsInput = updated
                }
            }
        }
        .tint(PfadTheme.gold)
    }

    private func providerRow(_ provider: ProviderInfoDTO) -> some View {
        let isSelected = vm.selectedProviderId == provider.id

        return Button {
            Task { await vm.selectProvider(provider) }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(provider.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.primary)

                    Spacer()

                    HStack(spacing: 5) {
                        Circle()
                            .fill(providerStatusColor(provider))
                            .frame(width: 7, height: 7)
                        Text(provider.availabilityLabel)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(provider.available ? Color.secondary : Color.orange)
                    }

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(PfadTheme.gold)
                    } else if vm.isUpdatingProvider {
                        ProgressView().controlSize(.mini)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    if !provider.plannerModel.isEmpty {
                        Text("Planner: \(provider.plannerModel)")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    if !provider.agentModel.isEmpty {
                        Text("Daily Agent: \(provider.agentModel)")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }

                if !provider.available, let reason = provider.reason, !reason.isEmpty {
                    Text(reason)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(vm.isUpdatingProvider)
    }

    private func providerStatusColor(_ provider: ProviderInfoDTO) -> Color {
        if provider.available { return .green }
        if provider.status.lowercased() == "restricted" { return .orange }
        return .orange.opacity(0.75)
    }

    private func connectorRow(_ connector: ConnectorStatusDTO) -> some View {
        LabeledContent(prettyConnectorName(connector.provider)) {
            HStack(spacing: 8) {
                let isConnected = connector.status == "connected"
                Circle()
                    .fill(isConnected ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(prettyConnectorStatus(connector.status))
                    .foregroundStyle(isConnected ? Color.primary : Color.orange)
                if !isConnected, let manageUrl = connector.manageUrl, let url = URL(string: manageUrl) {
                    Link("Allow", destination: url)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }
        }
    }

    private func prettyConnectorName(_ raw: String) -> String {
        switch raw.lowercased() {
        case "openrouter": return "OpenRouter"
        case "deepgram": return "Deepgram"
        case "openai": return "OpenAI"
        case "anthropic": return "Anthropic"
        case "box": return "Box"
        default: return raw.capitalized
        }
    }

    private func prettyConnectorStatus(_ raw: String) -> String {
        switch raw.lowercased() {
        case "connected": return "Connected"
        case "restricted": return "Restricted"
        case "not_configured", "unconfigured", "unknown": return "Not configured"
        default: return raw.capitalized
        }
    }
}

struct ArtifactPreviewSheet: View {
    let artifact: ArtifactInfo
    let content: String
    let isLoading: Bool
    @Environment(\.dismiss) private var dismiss

    private var isHTML: Bool {
        artifact.mimeType.lowercased().contains("html")
            || artifact.name.lowercased().hasSuffix(".html")
            || artifact.name.lowercased().hasSuffix(".htm")
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading guide…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if isHTML {
                    HTMLArtifactWebView(html: content)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    ScrollView {
                        Text(LocalizedStringKey(content))
                            .font(.system(.body, design: artifact.name.hasSuffix(".md") ? .default : .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                    }
                }
            }
            .navigationTitle(artifact.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !isLoading && !content.isEmpty {
                        ShareLink(item: content, subject: Text(artifact.title)) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(PfadTheme.gold)
    }
}

private struct HTMLArtifactWebView: UIViewRepresentable {
    let html: String

    final class Coordinator {
        var lastLoadedHTML: String?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        guard context.coordinator.lastLoadedHTML != html else { return }
        context.coordinator.lastLoadedHTML = html
        uiView.loadHTMLString(html, baseURL: nil)
    }
}
