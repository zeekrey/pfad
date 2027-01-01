import SwiftUI

@main
struct PfadIOSApp: App {
    @State private var vm = PfadViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootShellView(vm: vm)
                .tint(PfadTheme.gold)
                .preferredColorScheme(.light)
                .onAppear {
                    vm.start()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    vm.handleScenePhaseChange(newPhase)
                }
        }
    }
}

struct RootShellView: View {
    @Bindable var vm: PfadViewModel

    private var hideBottomBar: Bool {
        vm.selectedTab == .checkin && vm.isChatComposerFocused
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            MarbleBackgroundView()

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

            if !hideBottomBar {
                PfadBottomBar(vm: vm)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.28), value: hideBottomBar)
        .sheet(isPresented: $vm.showSettingsSheet) {
            SettingsSheet(vm: vm)
        }
        .sheet(isPresented: $vm.showGoalPlannerSheet) {
            GoalPlannerSheet(vm: vm)
        }
        .sheet(item: $vm.shareSheetQuest) { quest in
            ShareableCardSheet(vm: vm, quest: quest)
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

/// Minimal top-right Settings button — only shows a subtle indicator if disconnected or unauthorized.
struct SettingsToolbarButton: View {
    let status: ConnectionStatus
    let action: () -> Void

    private var needsAttention: Bool {
        switch status {
        case .connected, .connecting: return false
        case .unauthorized, .disconnected: return true
        }
    }

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "slider.horizontal.3")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(PfadTheme.ink)

                if needsAttention {
                    Circle()
                        .fill(status.color)
                        .frame(width: 7, height: 7)
                        .offset(x: 3, y: -2)
                }
            }
        }
        .accessibilityLabel("Settings, status \(status.label)")
    }
}
