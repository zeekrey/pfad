import SwiftUI

struct SettingsSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = ""
    @State private var tokenInput: String = ""
    @State private var instructionsInput: String = ""
    @State private var showSavedInstructionsBadge: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Settings, Providers & Diagnostics")
                        .font(.title3.weight(.bold))
                    Text("Switch AI providers, personalize coach instructions, and inspect Fly.io Sprite connectors.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
            }

            Form {
                // MARK: - Feature 1: Model Provider Selection
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        if let providerErr = vm.providerError {
                            ProviderConfigErrorBanner(
                                error: providerErr,
                                onOpenSettings: nil,
                                onDismiss: { vm.providerError = nil }
                            )
                        }

                        if let okMsg = vm.providerSuccessMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                Text(okMsg)
                                    .font(.callout.weight(.semibold))
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        ForEach(vm.effectiveProviders) { provider in
                            providerRow(provider)
                        }

                        HStack(spacing: 6) {
                            Image(systemName: "lock.shield")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("API keys & connectors live securely in Fly.io / Sprite—never stored on this Mac.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 4)
                } header: {
                    HStack {
                        Text("Model Provider")
                        Spacer()
                        if vm.isUpdatingProvider {
                            ProgressView().controlSize(.mini)
                        }
                    }
                }

                // MARK: - Feature 3: Custom Instructions
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tell Pfad your name, background, constraints, preferred tone, or anything it should always remember…")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        TextEditor(text: $instructionsInput)
                            .font(.body)
                            .scrollContentBackground(.hidden)
                            .padding(10)
                            .frame(minHeight: 108, maxHeight: 160)
                            .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        HStack(spacing: 10) {
                            Button {
                                saveInstructions()
                            } label: {
                                if vm.isSavingInstructions {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Label("Save Instructions", systemImage: "checkmark.circle.fill")
                                }
                            }
                            .buttonStyle(.glassProminent)
                            .tint(.teal)
                            .disabled(vm.isSavingInstructions || instructionsInput == vm.state.customInstructions)

                            if showSavedInstructionsBadge {
                                Label("Saved to Sprite", systemImage: "checkmark")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.green)
                                    .transition(.opacity)
                            }

                            Spacer()

                            Text("\(instructionsInput.count) chars")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    HStack {
                        Text("Custom Instructions")
                        if vm.hasCustomInstructions {
                            Text("Active")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(.teal.opacity(0.15), in: Capsule())
                                .foregroundStyle(.teal)
                        }
                    }
                }

                // MARK: - Sprite Connection
                Section("Fly.io Sprite Connection") {
                    TextField("Sprite URL", text: $urlInput)
                        .textFieldStyle(.roundedBorder)
                    SecureField("Sprites Bearer Token (stored in Keychain)", text: $tokenInput)
                        .textFieldStyle(.roundedBorder)

                    HStack {
                        Button("Save & Reconnect") {
                            vm.saveSettings(url: urlInput, token: tokenInput)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.teal)

                        Button("Refresh Health & Providers") {
                            Task { await vm.refreshHealthAndSnapshot() }
                        }
                        .buttonStyle(.glass)
                    }
                }

                // MARK: - Live Diagnostics (including OpenAI, Anthropic, Box connectors)
                Section("Live Diagnostics") {
                    LabeledContent("Bridge Status") {
                        HStack(spacing: 6) {
                            Circle().fill(vm.connectionStatus.color).frame(width: 8, height: 8)
                            Text(vm.connectionStatus.label)
                        }
                    }

                    LabeledContent("Active Provider") {
                        Text(vm.activeProviderName)
                            .fontWeight(.medium)
                    }

                    LabeledContent("Planner (Foundation) Model") {
                        Text(vm.activePlannerModel)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }

                    LabeledContent("Coach Agent Model") {
                        Text(vm.activeAgentModel)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }

                    if let health = vm.health {
                        LabeledContent("Sprite") { Text(health.sprite) }
                        LabeledContent("SQLite Store") {
                            Text(health.sqlitePath)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }

                        connectorRow(health.connectors.openrouter, fallbackLabel: "OpenRouter")
                        connectorRow(health.connectors.deepgram, fallbackLabel: "Deepgram")
                        if let openai = health.connectors.openai {
                            connectorRow(openai, fallbackLabel: "OpenAI")
                        }
                        if let anthropic = health.connectors.anthropic {
                            connectorRow(anthropic, fallbackLabel: "Anthropic")
                        }
                        if let box = health.connectors.box {
                            connectorRow(box, fallbackLabel: "Box Storage")
                        }
                    }
                }

                Section("Session Maintenance") {
                    Button("Reset Coaching Conversation", role: .destructive) {
                        Task { await vm.resetConversation() }
                    }
                }
            }
            .formStyle(.grouped)
        }
        .padding(22)
        .frame(width: 630, height: 680)
        .onAppear {
            urlInput = vm.spriteURL
            tokenInput = vm.bearerToken
            instructionsInput = vm.state.customInstructions
            vm.providerError = nil
        }
    }

    private func providerRow(_ provider: ProviderInfoDTO) -> some View {
        let isSelected = vm.selectedProviderId.lowercased() == provider.id.lowercased()
        let badge = availabilityBadge(for: provider)

        return Button {
            Task { await vm.selectProvider(provider) }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .teal : (provider.available ? .secondary : .secondary.opacity(0.45)))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(provider.name)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(badge.label)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(badge.color.opacity(0.16), in: Capsule())
                            .foregroundStyle(badge.color)
                    }

                    HStack(spacing: 12) {
                        Label("Planner: \(provider.plannerModel)", systemImage: "wand.and.stars")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        Label("Agent: \(provider.agentModel)", systemImage: "bubble.left.fill")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    if !provider.available, let reason = provider.reason, !reason.isEmpty {
                        Text(reason)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                            .lineLimit(2)
                    }
                }

                Spacer(minLength: 0)

                if !provider.available, let manageUrl = provider.manageUrl, let url = URL(string: manageUrl) {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.callout)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.orange)
                    .help("Configure \(provider.name) in Fly.io")
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? Color.teal.opacity(0.10) : Color.primary.opacity(0.035))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                isSelected ? Color.teal.opacity(0.50) : Color.primary.opacity(0.07),
                                lineWidth: 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(vm.isUpdatingProvider)
    }

    private func availabilityBadge(for provider: ProviderInfoDTO) -> (label: String, color: Color) {
        if provider.available {
            return ("Connected", .green)
        }
        if provider.status.lowercased() == "restricted" {
            return ("Restricted", .orange)
        }
        return ("Configure in Fly.io", .orange)
    }

    private func connectorRow(_ connector: ConnectorStatusDTO, fallbackLabel: String) -> some View {
        let label = connector.provider.isEmpty ? fallbackLabel : connector.provider.capitalized
        let isConnected = connector.status.lowercased() == "connected"
        let statusColor: Color = isConnected ? .green : (connector.status.lowercased() == "restricted" ? .orange : .secondary)

        return LabeledContent("\(label) Connector") {
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(connector.status.capitalized)
                    .foregroundStyle(isConnected ? Color.primary : statusColor)
                if !isConnected, let manageUrl = connector.manageUrl, let url = URL(string: manageUrl) {
                    Link(connector.status.lowercased() == "restricted" ? "Allow" : "Configure", destination: url)
                        .buttonStyle(.glass)
                        .controlSize(.mini)
                }
            }
        }
    }

    private func saveInstructions() {
        Task {
            let ok = await vm.saveCustomInstructions(instructionsInput)
            if ok {
                withAnimation(.spring(duration: 0.25)) {
                    showSavedInstructionsBadge = true
                }
                try? await Task.sleep(for: .seconds(3.0))
                withAnimation(.easeOut(duration: 0.25)) {
                    showSavedInstructionsBadge = false
                }
            }
        }
    }
}

/// Quick-access Custom Instructions modal triggered from Coach or the window toolbar.
struct CustomInstructionsSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var instructionsInput: String = ""
    @State private var savedRecently: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Image(systemName: "person.text.rectangle.fill")
                            .foregroundStyle(.teal)
                        Text("Custom Instructions")
                            .font(.title3.weight(.bold))
                    }
                    Text("Tell Pfad your name, background, constraints, preferred tone, or anything it should always remember…")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
            }

            TextEditor(text: $instructionsInput)
                .font(.body)
                .scrollContentBackground(.hidden)
                .padding(12)
                .frame(maxWidth: .infinity, minHeight: 200, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.background.secondary)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(.primary.opacity(0.08), lineWidth: 1)
                        )
                )

            HStack(spacing: 12) {
                Text("\(instructionsInput.count) characters")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)

                if savedRecently {
                    Label("Saved to Sprite", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                        .transition(.opacity)
                }

                Spacer()

                if !instructionsInput.isEmpty {
                    Button("Clear") {
                        instructionsInput = ""
                    }
                    .buttonStyle(.glass)
                }

                Button {
                    Task {
                        let ok = await vm.saveCustomInstructions(instructionsInput)
                        if ok {
                            withAnimation { savedRecently = true }
                            try? await Task.sleep(for: .seconds(1.2))
                            dismiss()
                        }
                    }
                } label: {
                    if vm.isSavingInstructions {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Save Instructions", systemImage: "checkmark")
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(.teal)
                .disabled(vm.isSavingInstructions)
                .keyboardShortcut("s", modifiers: .command)
            }
        }
        .padding(22)
        .frame(width: 560, height: 390)
        .onAppear {
            instructionsInput = vm.state.customInstructions
        }
    }
}

struct ArtifactPreviewSheet: View {
    let artifact: ArtifactInfo
    let content: String
    let isLoading: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(artifact.title)
                        .font(.title3.weight(.bold))
                    Text(artifact.name)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(18)

            Divider()

            if isLoading {
                VStack {
                    Spacer()
                    ProgressView("Loading guide from Sprite…")
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    Text(LocalizedStringKey(content))
                        .font(.system(.body, design: artifact.name.hasSuffix(".md") ? .default : .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(22)
                }
            }
        }
        .frame(width: 680, height: 560)
    }
}
