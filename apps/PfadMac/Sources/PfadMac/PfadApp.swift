import AppKit
import SwiftUI

@main
struct PfadMacApp: App {
    @State private var vm = PfadViewModel()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup("Pfad") {
            ContentView(vm: vm)
                .frame(minWidth: 900, minHeight: 640)
                .onAppear {
                    vm.start()
                }
        }
        .defaultSize(width: 1120, height: 760)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Connection Settings…") {
                    vm.showSettingsSheet = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

struct ContentView: View {
    @Bindable var vm: PfadViewModel

    var body: some View {
        NavigationSplitView {
            List(PfadTab.allCases, selection: $vm.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationTitle("Pfad")
            .safeAreaInset(edge: .bottom) {
                Button {
                    vm.showSettingsSheet = true
                } label: {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(vm.connectionStatus.color)
                            .frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(vm.connectionStatus.label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(vm.health?.model ?? "openai/gpt-6-luna")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "gearshape.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
            .navigationSplitViewColumnWidth(min: 195, ideal: 220, max: 260)
        } detail: {
            ZStack(alignment: .bottom) {
                Group {
                    switch vm.selectedTab {
                    case .today:
                        TodayView(vm: vm)
                    case .progress:
                        ProgressViewScreen(vm: vm)
                    case .checkin:
                        CheckinView(vm: vm)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Always-available floating Liquid Glass Push-to-Talk Dock on every screen
                PushToTalkDock(vm: vm)
            }
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    if let goal = vm.state.goal {
                        Button {
                            vm.selectedTab = .progress
                        } label: {
                            Label("Lv. \(goal.level)", systemImage: "star.circle.fill")
                                .font(.caption.weight(.semibold))
                        }
                        .help("\(goal.levelTitle) · \(goal.xp)/\(goal.nextLevelXp) XP")
                    }

                    Button {
                        Task { await vm.refreshHealthAndSnapshot() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help("Refresh from Sprite")

                    Button {
                        vm.showSettingsSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .help("Connection & Connector Diagnostics")
                }
            }
        }
        .sheet(isPresented: $vm.showSettingsSheet) {
            SettingsSheet(vm: vm)
        }
        .sheet(item: $vm.previewArtifact) { artifact in
            ArtifactPreviewSheet(
                artifact: artifact,
                content: vm.previewArtifactContent,
                isLoading: vm.isLoadingArtifact
            )
        }
    }
}
