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
                .frame(minWidth: 920, minHeight: 650)
                .onAppear {
                    vm.start()
                }
        }
        .defaultSize(width: 1140, height: 780)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings & Model Providers…") {
                    vm.showSettingsSheet = true
                }
                .keyboardShortcut(",", modifiers: .command)

                Button("Custom Instructions…") {
                    vm.showInstructionsSheet = true
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])

                Button("New Goal…") {
                    vm.showNewGoalSheet = true
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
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
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 5) {
                                Text(vm.connectionStatus.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("·")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(vm.activeProviderName)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.teal)
                                    .lineLimit(1)
                            }
                            Text(vm.activeAgentModel)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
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
                .help("Open Model Providers, Custom Instructions & Sprite Diagnostics")
            }
            .navigationSplitViewColumnWidth(min: 205, ideal: 230, max: 270)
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
                        vm.showNewGoalSheet = true
                    } label: {
                        Image(systemName: "plus.circle")
                    }
                    .help("New Goal & Foundation Quest Plan")

                    Button {
                        vm.showInstructionsSheet = true
                    } label: {
                        Image(systemName: vm.hasCustomInstructions ? "person.text.rectangle.fill" : "person.text.rectangle")
                            .foregroundStyle(vm.hasCustomInstructions ? .teal : .primary)
                    }
                    .help(vm.hasCustomInstructions ? "Custom Instructions (Active)" : "Custom Instructions")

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
                    .help("Model Providers, Custom Instructions & Diagnostics")
                }
            }
        }
        .sheet(isPresented: $vm.showSettingsSheet) {
            SettingsSheet(vm: vm)
        }
        .sheet(isPresented: $vm.showInstructionsSheet) {
            CustomInstructionsSheet(vm: vm)
        }
        .sheet(isPresented: $vm.showNewGoalSheet) {
            GoalCreatorSheet(vm: vm)
        }
        .sheet(isPresented: $vm.showCreateQuestSheet) {
            QuestEditorSheet(vm: vm, existingQuest: nil)
        }
        .sheet(item: $vm.editingQuest) { quest in
            QuestEditorSheet(vm: vm, existingQuest: quest)
        }
        .sheet(item: $vm.shareQuest) { quest in
            ShareableCardSheet(vm: vm, initialQuest: quest)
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
