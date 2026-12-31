import SwiftUI

struct SettingsSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = ""
    @State private var tokenInput: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Sprite Connection & Diagnostics")
                    .font(.title3.weight(.bold))
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
            }

            Form {
                Section("Fly.io Sprite") {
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

                        Button("Refresh Health") {
                            Task { await vm.refreshHealthAndSnapshot() }
                        }
                        .buttonStyle(.glass)
                    }
                }

                Section("Live Diagnostics") {
                    LabeledContent("Bridge Status") {
                        HStack(spacing: 6) {
                            Circle().fill(vm.connectionStatus.color).frame(width: 8, height: 8)
                            Text(vm.connectionStatus.label)
                        }
                    }

                    if let health = vm.health {
                        LabeledContent("Sprite") { Text(health.sprite) }
                        LabeledContent("Model") { Text(health.model) }
                        LabeledContent("SQLite Store") {
                            Text(health.sqlitePath)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                        connectorRow(health.connectors.openrouter)
                        connectorRow(health.connectors.deepgram)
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
        .frame(width: 540, height: 500)
        .onAppear {
            urlInput = vm.spriteURL
            tokenInput = vm.bearerToken
        }
    }

    private func connectorRow(_ connector: ConnectorStatusDTO) -> some View {
        LabeledContent("\(connector.provider.capitalized) Connector") {
            HStack(spacing: 8) {
                let isConnected = connector.status == "connected"
                Circle()
                    .fill(isConnected ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(connector.status.capitalized)
                    .foregroundStyle(isConnected ? Color.primary : Color.orange)
                if !isConnected, let manageUrl = connector.manageUrl, let url = URL(string: manageUrl) {
                    Link("Allow", destination: url)
                        .buttonStyle(.glass)
                        .controlSize(.mini)
                }
            }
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
