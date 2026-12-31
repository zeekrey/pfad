import SwiftUI
import WebKit

struct SettingsSheet: View {
    @Bindable var vm: PfadViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = ""
    @State private var tokenInput: String = ""
    @State private var showResetConfirmation: Bool = false

    var body: some View {
        NavigationStack {
            Form {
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

                Section("Diagnostics") {
                    LabeledContent("Status") {
                        HStack(spacing: 6) {
                            Circle().fill(vm.connectionStatus.color).frame(width: 8, height: 8)
                            Text(vm.connectionStatus.label)
                        }
                    }

                    if let health = vm.health {
                        LabeledContent("Sprite") { Text(health.sprite) }
                        LabeledContent("Model") {
                            Text(health.model)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        LabeledContent("SQLite") {
                            Text(health.sqlitePath)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.head)
                        }
                        connectorRow(health.connectors.openrouter)
                        connectorRow(health.connectors.deepgram)
                    }
                }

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
            }
        }
        .tint(PfadTheme.gold)
    }

    private func connectorRow(_ connector: ConnectorStatusDTO) -> some View {
        LabeledContent(connector.provider.capitalized) {
            HStack(spacing: 8) {
                let isConnected = connector.status == "connected"
                Circle()
                    .fill(isConnected ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(connector.status.capitalized)
                    .foregroundStyle(isConnected ? Color.primary : Color.orange)
                if !isConnected, let manageUrl = connector.manageUrl, let url = URL(string: manageUrl) {
                    Link("Allow", destination: url)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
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

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        uiView.loadHTMLString(html, baseURL: nil)
    }
}
