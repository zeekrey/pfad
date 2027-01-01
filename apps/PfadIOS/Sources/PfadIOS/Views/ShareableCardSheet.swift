import PhotosUI
import SwiftUI
import UIKit

enum ShareCardTheme: String, CaseIterable, Identifiable {
    case calacattaGold = "Calacatta Gold"
    case obsidianNoir = "Obsidian Noir"
    case champagneGlass = "Champagne Glass"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .calacattaGold: return "Calacatta"
        case .obsidianNoir: return "Obsidian"
        case .champagneGlass: return "Champagne"
        }
    }

    var swatchColors: [Color] {
        switch self {
        case .calacattaGold:
            return [Color(red: 0.97, green: 0.96, blue: 0.93), PfadTheme.goldLight]
        case .obsidianNoir:
            return [Color(red: 0.09, green: 0.09, blue: 0.09), PfadTheme.gold]
        case .champagneGlass:
            return [Color(red: 0.95, green: 0.90, blue: 0.82), Color(red: 0.85, green: 0.74, blue: 0.56)]
        }
    }
}

enum ShareCardAspect: String, CaseIterable, Identifiable {
    case story = "Story 4:5"
    case square = "Square 1:1"

    var id: String { rawValue }

    var logicalSize: CGSize {
        switch self {
        case .story: return CGSize(width: 360, height: 450)
        case .square: return CGSize(width: 360, height: 360)
        }
    }
}

// MARK: - Swift 6 Safe Photo Library Saver

@MainActor
private final class PhotoAlbumSaver: NSObject {
    private var completion: (@MainActor (Error?) -> Void)?

    func save(_ image: UIImage, completion: @escaping @MainActor (Error?) -> Void) {
        self.completion = completion
        UIImageWriteToSavedPhotosAlbum(
            image,
            self,
            #selector(handleSave(_:didFinishSavingWithError:contextInfo:)),
            nil
        )
    }

    @objc private func handleSave(
        _ image: UIImage,
        didFinishSavingWithError error: Error?,
        contextInfo: UnsafeMutableRawPointer?
    ) {
        let cb = completion
        completion = nil
        cb?(error)
    }
}

// MARK: - Shareable Card Studio Sheet

struct ShareableCardSheet: View {
    @Bindable var vm: PfadViewModel
    let quest: QuestTodoItem
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTheme: ShareCardTheme = .calacattaGold
    @State private var selectedAspect: ShareCardAspect = .story
    @State private var showTasksList: Bool = true
    @State private var showCaption: Bool = true

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var localPickedImage: UIImage?
    @State private var captionInput: String = ""
    @State private var lastBoxUploaded: Bool?
    @State private var lastBoxWarning: String?

    @State private var renderedImage: UIImage?
    @State private var previewContainerWidth: CGFloat = 360
    @State private var actionFeedback: String?
    @State private var feedbackTask: Task<Void, Never>?
    @State private var photoSaver = PhotoAlbumSaver()

    private var activeQuest: QuestTodoItem {
        vm.effectiveQuests.first(where: { $0.id == quest.id }) ?? quest
    }

    private var currentScreenshotImage: UIImage? {
        if let localPickedImage { return localPickedImage }
        if let filename = activeQuest.screenshot?.filename {
            return vm.screenshotImages[filename]
        }
        return nil
    }

    private var effectiveCaption: String {
        let trimmed = captionInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return activeQuest.screenshot?.caption ?? ""
    }

    private var isStoredInBox: Bool {
        if let lastBoxUploaded { return lastBoxUploaded }
        return activeQuest.screenshot?.isStoredInBox == true
    }

    private var accomplishedListForCard: [QuestTodoItem] {
        var list = vm.accomplishedQuests
        if !list.contains(where: { $0.id == activeQuest.id }) {
            list.insert(activeQuest, at: 0)
        }
        return Array(list.prefix(4))
    }

    private var cardModel: ShareableProgressCardView {
        ShareableProgressCardView(
            theme: selectedTheme,
            aspect: selectedAspect,
            goal: vm.state.goal,
            quest: activeQuest,
            screenshot: currentScreenshotImage,
            caption: showCaption ? effectiveCaption : "",
            completedCount: max(vm.completedQuestCount, activeQuest.isCompleted ? 1 : vm.completedQuestCount),
            totalCount: max(vm.effectiveQuests.count, 1),
            accomplishedTasks: showTasksList ? accomplishedListForCard : []
        )
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                MarbleBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Live Preview
                        previewSection

                        // Theme & Aspect Controls
                        styleControlsCard

                        // Step 1: Attach Screenshot (Box Storage)
                        screenshotSectionCard

                        // Overlay Options
                        optionsCard

                        // Step 2: Share & Save Actions
                        shareActionsCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 48)
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)

                if let feedback = actionFeedback {
                    Text(feedback)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PfadTheme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .glassEffect(.regular, in: .capsule)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle("Share Progress")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                captionInput = activeQuest.screenshot?.caption ?? ""
                if let filename = activeQuest.screenshot?.filename, !filename.isEmpty {
                    Task {
                        await vm.loadScreenshotIfNeeded(filename: filename)
                        rerenderCard()
                    }
                }
                rerenderCard()
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task { await handlePickedPhoto(newItem) }
            }
            .onChange(of: selectedTheme) { _, _ in rerenderCard() }
            .onChange(of: selectedAspect) { _, _ in rerenderCard() }
            .onChange(of: showTasksList) { _, _ in rerenderCard() }
            .onChange(of: showCaption) { _, _ in rerenderCard() }
            .onChange(of: captionInput) { _, _ in rerenderCard() }
            .onChange(of: activeQuest.screenshot?.filename) { _, newFilename in
                if let newFilename, !newFilename.isEmpty {
                    Task {
                        await vm.loadScreenshotIfNeeded(filename: newFilename)
                        rerenderCard()
                    }
                } else {
                    rerenderCard()
                }
            }
        }
        .tint(PfadTheme.gold)
    }

    // MARK: - Preview

    private var previewSection: some View {
        let scale = min(1.0, max(0.72, min(previewContainerWidth, 360) / 360.0))

        return VStack(spacing: 10) {
            cardModel
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: Color.black.opacity(0.14), radius: 22, x: 0, y: 12)
                .scaleEffect(scale)
                .frame(
                    width: selectedAspect.logicalSize.width * scale,
                    height: selectedAspect.logicalSize.height * scale
                )
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { newWidth in
                    if newWidth > 0 {
                        previewContainerWidth = newWidth
                    }
                }
                .animation(.spring(duration: 0.35, bounce: 0.18), value: selectedAspect)
                .animation(.easeInOut(duration: 0.25), value: selectedTheme)
        }
    }

    // MARK: - Style Controls

    private var styleControlsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("CARD STUDIO")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(PfadTheme.gold)
                Spacer()
                Picker("Aspect", selection: $selectedAspect) {
                    ForEach(ShareCardAspect.allCases) { aspect in
                        Text(aspect.rawValue).tag(aspect)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 196)
            }

            HStack(spacing: 10) {
                ForEach(ShareCardTheme.allCases) { theme in
                    let isSelected = selectedTheme == theme
                    Button {
                        Haptics.impact(.light)
                        selectedTheme = theme
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: theme.swatchColors,
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 16, height: 16)
                                .overlay(
                                    Circle().strokeBorder(Color.black.opacity(0.15), lineWidth: 0.5)
                                )

                            Text(theme.shortLabel)
                                .font(.caption.weight(isSelected ? .semibold : .medium))
                                .foregroundStyle(PfadTheme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(isSelected ? PfadTheme.gold.opacity(0.14) : Color.black.opacity(0.035))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(
                                    isSelected ? PfadTheme.gold : Color.clear,
                                    lineWidth: 1.2
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .pfadCard(cornerRadius: 22)
    }

    // MARK: - Step 1: Screenshot Attachment & Box Storage

    private var screenshotSectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("PROOF SCREENSHOT")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(PfadTheme.gold)
                Spacer()
                if vm.isUploadingScreenshot {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.mini)
                        Text("Uploading…")
                            .font(.caption)
                            .foregroundStyle(PfadTheme.stone)
                    }
                }
            }

            HStack(spacing: 10) {
                let photoButtonTitle = currentScreenshotImage == nil ? "Choose Photo" : "Replace Photo"
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(photoButtonTitle, systemImage: "photo.on.rectangle.angled")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                }
                .buttonStyle(.glass)
                .controlSize(.regular)
                .disabled(vm.isUploadingScreenshot)

                Button {
                    pasteScreenshot()
                } label: {
                    Label("Paste", systemImage: "doc.on.clipboard")
                        .font(.subheadline.weight(.semibold))
                        .padding(.vertical, 3)
                }
                .buttonStyle(.glass)
                .controlSize(.regular)
                .disabled(vm.isUploadingScreenshot)
            }

            // Caption input
            HStack(spacing: 8) {
                TextField("Optional caption for your card…", text: $captionInput)
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        Color.black.opacity(0.04),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )

                if let image = currentScreenshotImage,
                   captionInput.trimmingCharacters(in: .whitespacesAndNewlines) != (activeQuest.screenshot?.caption ?? "") {
                    Button("Save") {
                        Task { await uploadImage(image) }
                    }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                    .disabled(vm.isUploadingScreenshot)
                }
            }

            // Storage Status Badge (Box vs Sprite fallback)
            if activeQuest.screenshot != nil || lastBoxUploaded != nil {
                storageBadgeView
            }
        }
        .padding(16)
        .pfadCard(cornerRadius: 22)
    }

    @ViewBuilder
    private var storageBadgeView: some View {
        if isStoredInBox {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.icloud.fill")
                    .foregroundStyle(.green)
                Text("Stored in Box")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PfadTheme.ink)
                Spacer()
                if let urlStr = activeQuest.screenshot?.boxWebUrl, let url = URL(string: urlStr) {
                    Link(destination: url) {
                        Label("Open in Box", systemImage: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PfadTheme.gold)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.green.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: "externaldrive.badge.checkmark")
                        .foregroundStyle(PfadTheme.gold)
                    Text("Saved on Sprite · Configure Box connector in Fly.io to sync to Box")
                        .font(.caption)
                        .foregroundStyle(PfadTheme.stone)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let warn = lastBoxWarning ?? vm.screenshotUploadWarning, !warn.isEmpty {
                    Text(warn)
                        .font(.caption2)
                        .foregroundStyle(PfadTheme.stone.opacity(0.85))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PfadTheme.gold.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    // MARK: - Overlay Options

    private var optionsCard: some View {
        VStack(spacing: 0) {
            Toggle(isOn: $showTasksList) {
                Text("Show accomplished tasks")
                    .font(.subheadline)
                    .foregroundStyle(PfadTheme.ink)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            if !effectiveCaption.isEmpty {
                Divider().padding(.leading, 16)
                Toggle(isOn: $showCaption) {
                    Text("Show screenshot caption")
                        .font(.subheadline)
                        .foregroundStyle(PfadTheme.ink)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .pfadCard(cornerRadius: 20)
    }

    // MARK: - Step 2: Share & Save Actions

    private var shareActionsCard: some View {
        VStack(spacing: 10) {
            if let img = renderedImage {
                let swiftUIImage = Image(uiImage: img)
                ShareLink(
                    item: swiftUIImage,
                    preview: SharePreview(
                        "\(activeQuest.title) — Pfad",
                        image: swiftUIImage
                    )
                ) {
                    Label("Share Progress Card", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }

            HStack(spacing: 10) {
                Button {
                    copyRenderedCard()
                } label: {
                    Label("Copy Image", systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                }
                .buttonStyle(.glass)
                .controlSize(.regular)
                .disabled(renderedImage == nil)

                Button {
                    saveRenderedCardToPhotos()
                } label: {
                    Label("Save to Photos", systemImage: "square.and.arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                }
                .buttonStyle(.glass)
                .controlSize(.regular)
                .disabled(renderedImage == nil)
            }
        }
        .padding(16)
        .pfadCard(cornerRadius: 22, highlighted: true)
    }

    // MARK: - Actions

    private func handlePickedPhoto(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                localPickedImage = uiImage
                rerenderCard()
                await uploadImage(uiImage)
            }
        } catch {
            showFeedback("Couldn't read selected photo.")
            Haptics.notify(.error)
        }
        selectedPhotoItem = nil
    }

    private func pasteScreenshot() {
        guard let image = UIPasteboard.general.image else {
            Haptics.notify(.warning)
            showFeedback("No image found in clipboard.")
            return
        }
        Haptics.impact(.light)
        localPickedImage = image
        rerenderCard()
        Task { await uploadImage(image) }
    }

    private func uploadImage(_ image: UIImage) async {
        if let response = await vm.uploadScreenshot(
            for: activeQuest,
            image: image,
            caption: captionInput
        ) {
            lastBoxUploaded = response.boxUploaded
            lastBoxWarning = response.boxWarning
            rerenderCard()
            showFeedback(response.boxUploaded ? "Uploaded & synced to Box" : "Saved on Sprite")
        }
    }

    private func rerenderCard() {
        let renderer = ImageRenderer(content: cardModel)
        renderer.scale = 3.0
        renderer.proposedSize = ProposedViewSize(selectedAspect.logicalSize)
        renderedImage = renderer.uiImage
    }

    private func copyRenderedCard() {
        rerenderCard()
        guard let img = renderedImage else { return }
        UIPasteboard.general.image = img
        Haptics.notify(.success)
        showFeedback("Copied crisp 3× card to clipboard")
    }

    private func saveRenderedCardToPhotos() {
        rerenderCard()
        guard let img = renderedImage else { return }
        photoSaver.save(img) { error in
            if let error {
                Haptics.notify(.error)
                showFeedback("Save failed: \(error.localizedDescription)")
            } else {
                Haptics.notify(.success)
                showFeedback("Saved card to Photos")
            }
        }
    }

    private func showFeedback(_ message: String) {
        feedbackTask?.cancel()
        withAnimation(.spring(duration: 0.25)) {
            actionFeedback = message
        }
        feedbackTask = Task {
            try? await Task.sleep(for: .seconds(2.8))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                actionFeedback = nil
            }
        }
    }
}

// MARK: - Editorial Luxury Shareable Progress Card (Rendered at 3× via ImageRenderer)

struct ShareableProgressCardView: View {
    let theme: ShareCardTheme
    let aspect: ShareCardAspect
    let goal: GoalState?
    let quest: QuestTodoItem
    let screenshot: UIImage?
    let caption: String
    let completedCount: Int
    let totalCount: Int
    let accomplishedTasks: [QuestTodoItem]

    private var isSquare: Bool { aspect == .square }
    private var progressFraction: Double {
        guard totalCount > 0 else { return 0 }
        return min(1.0, max(0.0, Double(completedCount) / Double(totalCount)))
    }
    private var progressPercent: Int {
        Int((progressFraction * 100.0).rounded())
    }

    // Palette per theme
    private var primaryText: Color {
        switch theme {
        case .calacattaGold: return Color(red: 0.11, green: 0.11, blue: 0.10)
        case .obsidianNoir: return Color(red: 0.96, green: 0.94, blue: 0.90)
        case .champagneGlass: return Color(red: 0.16, green: 0.13, blue: 0.10)
        }
    }

    private var secondaryText: Color {
        switch theme {
        case .calacattaGold: return Color(red: 0.43, green: 0.41, blue: 0.38)
        case .obsidianNoir: return Color(red: 0.70, green: 0.67, blue: 0.62)
        case .champagneGlass: return Color(red: 0.44, green: 0.38, blue: 0.32)
        }
    }

    private var accentGold: Color {
        switch theme {
        case .calacattaGold: return PfadTheme.gold
        case .obsidianNoir: return PfadTheme.goldLight
        case .champagneGlass: return Color(red: 0.62, green: 0.46, blue: 0.19)
        }
    }

    private var surfaceFill: Color {
        switch theme {
        case .calacattaGold: return Color.white.opacity(0.84)
        case .obsidianNoir: return Color.white.opacity(0.065)
        case .champagneGlass: return Color.white.opacity(0.56)
        }
    }

    private var borderStroke: Color {
        switch theme {
        case .calacattaGold: return PfadTheme.gold.opacity(0.28)
        case .obsidianNoir: return PfadTheme.goldLight.opacity(0.32)
        case .champagneGlass: return PfadTheme.gold.opacity(0.34)
        }
    }

    private var trackFill: Color {
        switch theme {
        case .obsidianNoir: return Color.white.opacity(0.12)
        default: return Color.black.opacity(0.08)
        }
    }

    private var screenshotHeight: CGFloat {
        if isSquare {
            return accomplishedTasks.isEmpty ? 156 : 114
        } else {
            return accomplishedTasks.isEmpty ? 228 : 162
        }
    }

    var body: some View {
        ZStack {
            cardBackground

            VStack(alignment: .leading, spacing: isSquare ? 10 : 13) {
                // 1. Editorial Header: Pfad /pfaːt/ + Level Pill
                HStack(alignment: .center, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("Pfad")
                            .font(.system(size: 19, weight: .semibold, design: .serif))
                            .foregroundStyle(primaryText)
                        Text("/pfaːt/")
                            .font(.system(size: 11, weight: .regular, design: .serif))
                            .foregroundStyle(secondaryText.opacity(0.85))
                    }

                    Spacer()

                    if let goal {
                        Text("Lv. \(goal.level) · \(goal.levelTitle)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(accentGold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(surfaceFill, in: Capsule())
                            .overlay(Capsule().strokeBorder(borderStroke, lineWidth: 0.75))
                    }
                }

                // 2. Framed User Screenshot (or Editorial Emblem if none attached)
                screenshotFrame

                // 3. Accomplished Quest + Goal Title
                VStack(alignment: .leading, spacing: 3) {
                    if let goal, !goal.title.isEmpty {
                        Text(goal.title.uppercased())
                            .font(.system(size: 9.5, weight: .semibold))
                            .tracking(1.4)
                            .foregroundStyle(accentGold)
                            .lineLimit(1)
                    }

                    Text(quest.title)
                        .font(.system(size: isSquare ? 17 : 19, weight: .semibold, design: .serif))
                        .foregroundStyle(primaryText)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // 4. Progress Summary: Gold Bar + Quests Accomplished + XP
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(completedCount) of \(totalCount) Quests Accomplished")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(primaryText.opacity(0.9))
                        Spacer()
                        HStack(spacing: 6) {
                            Text("\(progressPercent)%")
                                .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(accentGold)
                            if let goal {
                                Text("·")
                                    .foregroundStyle(secondaryText.opacity(0.5))
                                Text("\(goal.xp) XP")
                                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                                    .foregroundStyle(secondaryText)
                            }
                        }
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(trackFill)
                            Capsule()
                                .fill(PfadTheme.goldGradient)
                                .frame(width: max(8, geo.size.width * progressFraction))
                        }
                    }
                    .frame(height: 5)
                }

                // 5. Accomplished Tasks Mini-Checklist
                if !accomplishedTasks.isEmpty {
                    VStack(alignment: .leading, spacing: isSquare ? 4 : 5) {
                        ForEach(accomplishedTasks.prefix(isSquare ? 3 : 4)) { item in
                            HStack(spacing: 7) {
                                ZStack {
                                    Circle()
                                        .fill(accentGold.opacity(theme == .obsidianNoir ? 0.22 : 0.16))
                                        .frame(width: 14, height: 14)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 7.5, weight: .bold))
                                        .foregroundStyle(accentGold)
                                }
                                Text(item.title)
                                    .font(.system(size: 10.5, weight: item.id == quest.id ? .semibold : .regular))
                                    .foregroundStyle(item.id == quest.id ? primaryText : secondaryText)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, isSquare ? 7 : 9)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(surfaceFill)
                            .overlay(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .strokeBorder(borderStroke.opacity(0.75), lineWidth: 0.6)
                            )
                    )
                }

                Spacer(minLength: 0)
            }
            .padding(20)
        }
        .frame(width: aspect.logicalSize.width, height: aspect.logicalSize.height)
    }

    @ViewBuilder
    private var screenshotFrame: some View {
        ZStack(alignment: .bottomLeading) {
            if let screenshot {
                Image(uiImage: screenshot)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: screenshotHeight)
                    .clipped()
            } else {
                ZStack {
                    LinearGradient(
                        colors: theme == .obsidianNoir
                            ? [Color.white.opacity(0.06), PfadTheme.gold.opacity(0.14)]
                            : [PfadTheme.gold.opacity(0.07), PfadTheme.goldLight.opacity(0.18)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(accentGold.opacity(0.16))
                                .frame(width: 44, height: 44)
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(accentGold)
                        }
                        Text("Quest Accomplished")
                            .font(.system(size: 12, weight: .semibold, design: .serif))
                            .foregroundStyle(primaryText.opacity(0.85))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: screenshotHeight)
            }

            // Optional caption overlay
            if !caption.isEmpty {
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.58)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 44)

                Text(caption)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .padding(.horizontal, 11)
                    .padding(.bottom, 8)
            }
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 4) {
                Image(systemName: "checkmark")
                    .font(.system(size: 8.5, weight: .bold))
                Text("Accomplished")
                    .font(.system(size: 9.5, weight: .semibold))
            }
            .foregroundStyle(theme == .obsidianNoir ? Color(red: 0.10, green: 0.09, blue: 0.08) : .white)
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [PfadTheme.gold, PfadTheme.goldLight],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .shadow(color: Color.black.opacity(0.18), radius: 5, x: 0, y: 2)
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(borderStroke, lineWidth: 1.0)
        )
        .shadow(color: Color.black.opacity(theme == .obsidianNoir ? 0.35 : 0.08), radius: 12, x: 0, y: 5)
    }

    @ViewBuilder
    private var cardBackground: some View {
        switch theme {
        case .calacattaGold:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.985, green: 0.978, blue: 0.960),
                        Color(red: 0.962, green: 0.946, blue: 0.916),
                        Color(red: 0.980, green: 0.970, blue: 0.950)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Subtle editorial gold marble light sweeps
                RadialGradient(
                    colors: [PfadTheme.goldLight.opacity(0.24), Color.clear],
                    center: .topTrailing,
                    startRadius: 10,
                    endRadius: 230
                )
                RadialGradient(
                    colors: [PfadTheme.gold.opacity(0.12), Color.clear],
                    center: .bottomLeading,
                    startRadius: 10,
                    endRadius: 200
                )

                // Subtle architectural hairline frame
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(PfadTheme.gold.opacity(0.22), lineWidth: 0.8)
                    .padding(7)
            }

        case .obsidianNoir:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.08, blue: 0.075),
                        Color(red: 0.13, green: 0.115, blue: 0.095),
                        Color(red: 0.07, green: 0.07, blue: 0.068)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [PfadTheme.gold.opacity(0.26), Color.clear],
                    center: .topTrailing,
                    startRadius: 12,
                    endRadius: 240
                )
                RadialGradient(
                    colors: [PfadTheme.goldLight.opacity(0.12), Color.clear],
                    center: .bottomLeading,
                    startRadius: 8,
                    endRadius: 210
                )

                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(PfadTheme.goldLight.opacity(0.26), lineWidth: 0.8)
                    .padding(7)
            }

        case .champagneGlass:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.96, green: 0.92, blue: 0.86),
                        Color(red: 0.91, green: 0.84, blue: 0.73),
                        Color(red: 0.97, green: 0.94, blue: 0.89)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [Color.white.opacity(0.62), Color.clear],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 240
                )
                RadialGradient(
                    colors: [PfadTheme.gold.opacity(0.20), Color.clear],
                    center: .bottomTrailing,
                    startRadius: 10,
                    endRadius: 230
                )

                // Frosted luminous inner glass pane
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.32))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.65), lineWidth: 1.0)
                    )
                    .padding(8)
            }
        }
    }
}
