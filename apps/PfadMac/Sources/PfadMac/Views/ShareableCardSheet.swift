import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum ShareCardTheme: String, CaseIterable, Identifiable {
    case obsidianNoir = "Obsidian Noir"
    case calacattaEditorial = "Calacatta Editorial"
    case alpineGlass = "Alpine Glass"

    var id: String { rawValue }

    var swatchColors: [Color] {
        switch self {
        case .obsidianNoir:
            return [Color(red: 0.06, green: 0.07, blue: 0.09), Color(red: 0.89, green: 0.78, blue: 0.56)]
        case .calacattaEditorial:
            return [Color(red: 0.96, green: 0.94, blue: 0.90), Color(red: 0.62, green: 0.46, blue: 0.20)]
        case .alpineGlass:
            return [Color(red: 0.04, green: 0.16, blue: 0.22), Color(red: 0.45, green: 0.91, blue: 0.83)]
        }
    }

    var primaryText: Color {
        switch self {
        case .calacattaEditorial:
            return Color(red: 0.10, green: 0.11, blue: 0.13)
        case .obsidianNoir, .alpineGlass:
            return Color(red: 0.97, green: 0.97, blue: 0.95)
        }
    }

    var secondaryText: Color {
        switch self {
        case .calacattaEditorial:
            return Color(red: 0.36, green: 0.35, blue: 0.32)
        case .obsidianNoir:
            return Color(red: 0.72, green: 0.71, blue: 0.68)
        case .alpineGlass:
            return Color(red: 0.78, green: 0.90, blue: 0.89)
        }
    }

    var accent: Color {
        switch self {
        case .obsidianNoir:
            return Color(red: 0.89, green: 0.78, blue: 0.56) // champagne gold
        case .calacattaEditorial:
            return Color(red: 0.61, green: 0.45, blue: 0.19) // burnished gold
        case .alpineGlass:
            return Color(red: 0.45, green: 0.92, blue: 0.84) // glacial mint
        }
    }

    var secondaryAccent: Color {
        switch self {
        case .obsidianNoir:
            return Color(red: 0.98, green: 0.89, blue: 0.70)
        case .calacattaEditorial:
            return Color(red: 0.80, green: 0.63, blue: 0.33)
        case .alpineGlass:
            return Color(red: 0.96, green: 0.80, blue: 0.55)
        }
    }

    var surfaceFill: Color {
        switch self {
        case .obsidianNoir:
            return Color.white.opacity(0.065)
        case .calacattaEditorial:
            return Color.black.opacity(0.04)
        case .alpineGlass:
            return Color.white.opacity(0.10)
        }
    }

    var borderStroke: Color {
        switch self {
        case .obsidianNoir:
            return Color(red: 0.89, green: 0.78, blue: 0.56).opacity(0.24)
        case .calacattaEditorial:
            return Color(red: 0.61, green: 0.45, blue: 0.19).opacity(0.22)
        case .alpineGlass:
            return Color.white.opacity(0.22)
        }
    }
}

enum ShareCardFormat: String, CaseIterable, Identifiable {
    case portrait = "Portrait 4:5"
    case square = "Square 1:1"

    var id: String { rawValue }

    var logicalSize: CGSize {
        switch self {
        case .portrait: return CGSize(width: 540, height: 675) // @2x -> 1080x1350
        case .square: return CGSize(width: 540, height: 540)   // @2x -> 1080x1080
        }
    }

    var pixelLabel: String {
        switch self {
        case .portrait: return "1080 × 1350"
        case .square: return "1080 × 1080"
        }
    }
}

struct ShareableCardSheet: View {
    @Bindable var vm: PfadViewModel
    let initialQuest: QuestTodoItem
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTheme: ShareCardTheme = .obsidianNoir
    @State private var selectedFormat: ShareCardFormat = .portrait
    @State private var showAccomplishedStrip: Bool = true
    @State private var showCaption: Bool = true
    @State private var captionInput: String = ""

    @State private var localImage: NSImage?
    @State private var pendingUploadData: Data?
    @State private var pendingUploadMime: String = "image/jpeg"
    @State private var pendingUploadFilename: String = "accomplishment.jpg"

    @State private var isDropTargeted: Bool = false
    @State private var feedbackMessage: String?
    @State private var feedbackIsError: Bool = false
    @State private var shareAnchorView: NSView?

    private var quest: QuestTodoItem {
        vm.latestQuest(for: initialQuest)
    }

    private var displayImage: NSImage? {
        if let localImage { return localImage }
        if let filename = quest.screenshot?.filename, let cached = vm.screenshotImages[filename] {
            return cached
        }
        return nil
    }

    private var activeCaption: String? {
        let trimmed = captionInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let serverCap = quest.screenshot?.caption, !serverCap.isEmpty { return serverCap }
        return nil
    }

    private var accomplishedList: [QuestTodoItem] {
        var done = vm.completedQuests
        if !done.contains(where: { $0.id == quest.id }) {
            done.insert(quest, at: 0)
        }
        return Array(done.prefix(4))
    }

    private var cardView: ShareableProgressCardView {
        ShareableProgressCardView(
            theme: selectedTheme,
            format: selectedFormat,
            quest: quest,
            goal: vm.state.goal,
            screenshotImage: displayImage,
            caption: showCaption ? activeCaption : nil,
            completedCount: max(vm.completedQuestsCount, quest.isCompleted ? 1 : 0),
            totalCount: max(vm.totalQuestsCount, 1),
            accomplishedQuests: showAccomplishedStrip ? accomplishedList : []
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Studio Header
            HStack(spacing: 12) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.title2)
                    .foregroundStyle(.teal)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Accomplishment Studio")
                        .font(.title3.weight(.bold))
                    Text(quest.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if let feedbackMessage {
                    HStack(spacing: 6) {
                        Image(systemName: feedbackIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundStyle(feedbackIsError ? .orange : .green)
                        Text(feedbackMessage)
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .glassEffect(.regular.tint((feedbackIsError ? Color.orange : Color.green).opacity(0.18)), in: .capsule)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }

                Button("Done") { dismiss() }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)

            Divider()

            // Split Studio Body
            HStack(spacing: 0) {
                controlsColumn
                    .frame(width: 375)

                Divider()

                previewCanvas
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: 1020, height: 730)
        .onAppear {
            captionInput = quest.screenshot?.caption ?? ""
            if let filename = quest.screenshot?.filename, !filename.isEmpty {
                Task { await vm.loadScreenshot(filename: filename) }
            }
        }
    }

    // MARK: - Left Controls Column

    private var controlsColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Step 1: Screenshot Attachment
                VStack(alignment: .leading, spacing: 12) {
                    Label("1. Attach Accomplishment Screenshot", systemImage: "photo.badge.plus")
                        .font(.headline)

                    // Drop Zone
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isDropTargeted ? Color.teal.opacity(0.16) : Color.primary.opacity(0.04))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(
                                        isDropTargeted ? Color.teal : Color.secondary.opacity(0.32),
                                        style: StrokeStyle(lineWidth: isDropTargeted ? 2 : 1.2, dash: [6, 5])
                                    )
                            )

                        if let img = displayImage {
                            HStack(spacing: 12) {
                                Image(nsImage: img)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 78, height: 62)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(.white.opacity(0.2), lineWidth: 1)
                                    )

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(vm.isUploadingScreenshot ? "Uploading screenshot…" : "Screenshot attached")
                                        .font(.subheadline.weight(.semibold))
                                    Text("Drop another image, paste, or choose a file to replace.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }

                                Spacer()

                                if vm.isUploadingScreenshot {
                                    ProgressView().controlSize(.small)
                                }
                            }
                            .padding(12)
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "arrow.down.doc.fill")
                                    .font(.title2)
                                    .foregroundStyle(.teal)
                                Text("Drop a screenshot here")
                                    .font(.subheadline.weight(.semibold))
                                Text("PNG, JPEG, HEIC · or paste with the button below after ⌘⇧⌃4")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(18)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 96)
                    .onDrop(of: [.fileURL, .image, .png, .jpeg, .tiff], isTargeted: $isDropTargeted) { providers in
                        handleDrop(providers: providers)
                    }

                    HStack(spacing: 8) {
                        Button {
                            chooseImageFile()
                        } label: {
                            Label("Choose Image…", systemImage: "folder")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.regular)

                        Button {
                            pasteScreenshotFromClipboard()
                        } label: {
                            Label("Paste Screenshot", systemImage: "doc.on.clipboard")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.teal)
                        .controlSize(.regular)
                    }

                    // Caption input
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Optional Caption")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 8) {
                            TextField("e.g. Nailed the full chord progression cleanly!", text: $captionInput)
                                .textFieldStyle(.roundedBorder)
                            if displayImage != nil && captionInput.trimmingCharacters(in: .whitespacesAndNewlines) != (quest.screenshot?.caption ?? "") {
                                Button("Save") {
                                    reuploadWithUpdatedCaption()
                                }
                                .buttonStyle(.glass)
                                .controlSize(.small)
                                .disabled(vm.isUploadingScreenshot)
                            }
                        }
                    }

                    // Storage Badge (Box vs Sprite)
                    storageStatusBadge
                }

                Divider()

                // Step 2: Card Customization
                VStack(alignment: .leading, spacing: 14) {
                    Label("2. Style Your Progress Card", systemImage: "paintpalette.fill")
                        .font(.headline)

                    // Theme Swatch Picker
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Editorial Theme")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 8) {
                            ForEach(ShareCardTheme.allCases) { theme in
                                Button {
                                    withAnimation(.spring(duration: 0.25)) {
                                        selectedTheme = theme
                                    }
                                } label: {
                                    HStack(spacing: 10) {
                                        LinearGradient(
                                            colors: theme.swatchColors,
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                        .frame(width: 28, height: 28)
                                        .clipShape(Circle())
                                        .overlay(Circle().strokeBorder(.primary.opacity(0.18), lineWidth: 1))

                                        Text(theme.rawValue)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(.primary)

                                        Spacer()

                                        if selectedTheme == theme {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(.teal)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(selectedTheme == theme ? Color.teal.opacity(0.12) : Color.primary.opacity(0.04))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(
                                                        selectedTheme == theme ? Color.teal.opacity(0.45) : Color.primary.opacity(0.06),
                                                        lineWidth: 1
                                                    )
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Format Picker
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Card Aspect Ratio")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Picker("Format", selection: $selectedFormat) {
                            ForEach(ShareCardFormat.allCases) { fmt in
                                Text("\(fmt.rawValue) (\(fmt.pixelLabel))").tag(fmt)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }

                    // Toggles
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("Show Accomplished Quests Strip", isOn: $showAccomplishedStrip)
                            .toggleStyle(.switch)
                            .font(.callout)

                        Toggle("Show Screenshot Caption", isOn: $showCaption)
                            .toggleStyle(.switch)
                            .font(.callout)
                    }
                }

                Divider()

                // Step 3: Export & Share
                VStack(alignment: .leading, spacing: 10) {
                    Label("3. Export & Share (2× Retina PNG)", systemImage: "square.and.arrow.up")
                        .font(.headline)

                    HStack(spacing: 8) {
                        Button {
                            copyCardToPasteboard()
                        } label: {
                            Label("Copy Image", systemImage: "doc.on.doc")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.teal)

                        Button {
                            saveCardPNG()
                        } label: {
                            Label("Save PNG…", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                    }

                    Button {
                        openNativeSharePicker()
                    } label: {
                        Label("Share via macOS…", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .background(SharingAnchorRepresentable(anchorView: $shareAnchorView))
                }
            }
            .padding(20)
        }
    }

    @ViewBuilder
    private var storageStatusBadge: some View {
        let screenshot = quest.screenshot
        let boxUploaded = vm.lastBoxUploadInfo?.boxUploaded ?? screenshot?.isStoredInBox ?? false
        let boxWarning = vm.lastBoxUploadInfo?.boxWarning

        if screenshot != nil || vm.lastBoxUploadInfo != nil {
            if boxUploaded {
                HStack(spacing: 8) {
                    Image(systemName: "shippingbox.fill")
                        .foregroundStyle(.green)
                    Text("Stored in Box")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    if let webUrl = screenshot?.boxWebUrl, let url = URL(string: webUrl) {
                        Link(destination: url) {
                            Label("Open", systemImage: "arrow.up.right.square")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.teal)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "externaldrive.fill.badge.checkmark")
                            .foregroundStyle(.orange)
                        Text("Saved on Sprite · Configure Box connector in Fly.io to sync to Box")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    if let boxWarning, !boxWarning.isEmpty {
                        Text(boxWarning)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    // MARK: - Right Live Preview Canvas

    private var previewCanvas: some View {
        ZStack {
            // Subtle studio drafting surface
            LinearGradient(
                colors: [
                    Color(nsColor: .windowBackgroundColor),
                    Color.primary.opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            GeometryReader { geo in
                let target = selectedFormat.logicalSize
                let availW = max(200, geo.size.width - 56)
                let availH = max(200, geo.size.height - 64)
                let scale = min(availW / target.width, availH / target.height, 1.0)

                VStack(spacing: 12) {
                    cardView
                        .frame(width: target.width, height: target.height)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.28), radius: 28, x: 0, y: 14)
                        .scaleEffect(scale)
                        .frame(width: target.width * scale, height: target.height * scale)

                    Text("\(selectedTheme.rawValue) · \(selectedFormat.pixelLabel) PNG")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    // MARK: - Image Ingestion & Upload

    private func chooseImageFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.png, .jpeg, .heic, .tiff, .image]
        panel.message = "Choose a screenshot or proof of accomplishment"

        if panel.runModal() == .OK, let url = panel.url {
            ingestImageFromFileURL(url)
        }
    }

    private func pasteScreenshotFromClipboard() {
        let pb = NSPasteboard.general

        // Check direct image data (PNG / TIFF / NSImage)
        if let pngData = pb.data(forType: .png), let img = NSImage(data: pngData) {
            ingestImage(img, filename: "pasted-screenshot.png")
            return
        }
        if let tiffData = pb.data(forType: .tiff), let img = NSImage(data: tiffData) {
            ingestImage(img, filename: "pasted-screenshot.png")
            return
        }
        if let img = NSImage(pasteboard: pb) {
            ingestImage(img, filename: "pasted-screenshot.png")
            return
        }
        if let urls = pb.readObjects(forClasses: [NSURL.self]) as? [URL], let first = urls.first {
            ingestImageFromFileURL(first)
            return
        }

        showFeedback("No image found on clipboard. Take a screenshot with ⌘⇧⌃4 first.", isError: true)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    let url: URL?
                    if let data = item as? Data {
                        url = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let directURL = item as? URL {
                        url = directURL
                    } else {
                        url = nil
                    }
                    if let url {
                        Task { @MainActor in
                            self.ingestImageFromFileURL(url)
                        }
                    }
                }
                return true
            }

            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                    guard let data else { return }
                    Task { @MainActor in
                        if let img = NSImage(data: data) {
                            self.ingestImage(img, filename: "dropped-screenshot.png")
                        }
                    }
                }
                return true
            }
        }
        return false
    }

    private func ingestImageFromFileURL(_ url: URL) {
        guard let data = try? Data(contentsOf: url), let img = NSImage(data: data) else {
            showFeedback("Could not read image from \(url.lastPathComponent).", isError: true)
            return
        }
        ingestImage(img, filename: url.lastPathComponent)
    }

    private func ingestImage(_ image: NSImage, filename: String) {
        guard let encoded = encodeImageForUpload(image) else {
            showFeedback("Could not process image format.", isError: true)
            return
        }
        localImage = image
        pendingUploadData = encoded.data
        pendingUploadMime = encoded.mimeType
        pendingUploadFilename = filename

        Task {
            let result = await vm.uploadScreenshot(
                questId: quest.id,
                imageData: encoded.data,
                mimeType: encoded.mimeType,
                filename: filename,
                caption: captionInput
            )
            if let result {
                if result.boxUploaded {
                    showFeedback("Uploaded & synced to Box", isError: false)
                } else {
                    showFeedback("Uploaded to Sprite", isError: false)
                }
            } else {
                showFeedback("Upload failed—card preview still works locally", isError: true)
            }
        }
    }

    private func reuploadWithUpdatedCaption() {
        if let data = pendingUploadData {
            Task {
                let res = await vm.uploadScreenshot(
                    questId: quest.id,
                    imageData: data,
                    mimeType: pendingUploadMime,
                    filename: pendingUploadFilename,
                    caption: captionInput
                )
                showFeedback(res != nil ? "Caption saved" : "Could not save caption", isError: res == nil)
            }
        } else if let img = displayImage, let encoded = encodeImageForUpload(img) {
            Task {
                let res = await vm.uploadScreenshot(
                    questId: quest.id,
                    imageData: encoded.data,
                    mimeType: encoded.mimeType,
                    filename: quest.screenshot?.filename ?? "screenshot.jpg",
                    caption: captionInput
                )
                showFeedback(res != nil ? "Caption saved" : "Could not save caption", isError: res == nil)
            }
        }
    }

    private func encodeImageForUpload(_ image: NSImage, maxDimension: CGFloat = 1800) -> (data: Data, mimeType: String)? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }

        let origW = CGFloat(cgImage.width)
        let origH = CGFloat(cgImage.height)
        let longest = max(origW, origH)
        let scale = longest > maxDimension ? (maxDimension / longest) : 1.0
        let targetW = max(1, Int((origW * scale).rounded()))
        let targetH = max(1, Int((origH * scale).rounded()))

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: targetW,
            pixelsHigh: targetH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return nil
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        let drawRect = NSRect(x: 0, y: 0, width: targetW, height: targetH)
        image.draw(in: drawRect, from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        if let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.88]) {
            return (jpeg, "image/jpeg")
        }
        if let png = rep.representation(using: .png, properties: [:]) {
            return (png, "image/png")
        }
        return nil
    }

    // MARK: - 2x ImageRenderer Export & Share

    private func renderHighResPNG() -> (image: NSImage, pngData: Data)? {
        let size = selectedFormat.logicalSize
        let renderer = ImageRenderer(
            content: cardView
                .frame(width: size.width, height: size.height)
                .environment(\.colorScheme, selectedTheme == .calacattaEditorial ? .light : .dark)
        )
        renderer.scale = 2.0
        renderer.proposedSize = ProposedViewSize(size)

        guard let cgImage = renderer.cgImage else { return nil }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        rep.size = size
        guard let pngData = rep.representation(using: .png, properties: [:]) else { return nil }
        let nsImage = NSImage(size: size)
        nsImage.addRepresentation(rep)
        return (nsImage, pngData)
    }

    private func copyCardToPasteboard() {
        guard let rendered = renderHighResPNG() else {
            showFeedback("Could not render card image.", isError: true)
            return
        }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(rendered.pngData, forType: .png)
        if let tiff = rendered.image.tiffRepresentation {
            pb.setData(tiff, forType: .tiff)
        }
        showFeedback("Copied \(selectedFormat.pixelLabel) card to clipboard!", isError: false)
    }

    private func saveCardPNG() {
        guard let rendered = renderHighResPNG() else {
            showFeedback("Could not render card image.", isError: true)
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        let slug = quest.title
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .prefix(4)
            .joined(separator: "-")
        panel.nameFieldStringValue = "pfad-\(slug.isEmpty ? "accomplishment" : slug).png"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try rendered.pngData.write(to: url, options: .atomic)
                showFeedback("Saved \(url.lastPathComponent)", isError: false)
            } catch {
                showFeedback("Save failed: \(error.localizedDescription)", isError: true)
            }
        }
    }

    private func openNativeSharePicker() {
        guard let rendered = renderHighResPNG() else {
            showFeedback("Could not render card image.", isError: true)
            return
        }
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("Pfad-Progress-Card-\(UUID().uuidString.prefix(6)).png")
        try? rendered.pngData.write(to: tempURL, options: .atomic)

        let items: [Any] = FileManager.default.fileExists(atPath: tempURL.path) ? [tempURL] : [rendered.image]
        let picker = NSSharingServicePicker(items: items)
        if let anchor = shareAnchorView {
            picker.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
        } else if let contentView = NSApp.keyWindow?.contentView {
            let rect = NSRect(x: contentView.bounds.midX, y: contentView.bounds.midY, width: 1, height: 1)
            picker.show(relativeTo: rect, of: contentView, preferredEdge: .minY)
        }
    }

    private func showFeedback(_ message: String, isError: Bool) {
        withAnimation(.spring(duration: 0.25)) {
            feedbackMessage = message
            feedbackIsError = isError
        }
        Task {
            try? await Task.sleep(for: .seconds(3.2))
            withAnimation(.easeOut(duration: 0.25)) {
                if feedbackMessage == message {
                    feedbackMessage = nil
                }
            }
        }
    }
}

private struct SharingAnchorRepresentable: NSViewRepresentable {
    @Binding var anchorView: NSView?

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        Task { @MainActor in
            self.anchorView = view
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

// MARK: - Magazine-Grade Shareable Progress Card View

struct ShareableProgressCardView: View {
    let theme: ShareCardTheme
    let format: ShareCardFormat
    let quest: QuestTodoItem
    let goal: GoalState?
    let screenshotImage: NSImage?
    let caption: String?
    let completedCount: Int
    let totalCount: Int
    let accomplishedQuests: [QuestTodoItem]

    private var completionFraction: Double {
        guard totalCount > 0 else { return 0 }
        return min(1.0, max(0.0, Double(completedCount) / Double(totalCount)))
    }

    private var completionPercent: Int {
        Int((completionFraction * 100).rounded())
    }

    private var isSquare: Bool { format == .square }

    private var stampLabel: String {
        if let completedAt = quest.completedAt, !completedAt.isEmpty {
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = iso.date(from: completedAt) ?? ISO8601DateFormatter().date(from: completedAt) {
                return date.formatted(.dateTime.month(.abbreviated).day().year()).uppercased()
            }
        }
        return Date.now.formatted(.dateTime.month(.abbreviated).day().year()).uppercased()
    }

    var body: some View {
        ZStack {
            cardBackground

            // Fine editorial hairline inner frame
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(theme.borderStroke, lineWidth: 1)
                .padding(14)

            VStack(alignment: .leading, spacing: isSquare ? 13 : 16) {
                editorialHeader
                heroShowcase
                questTitleSection
                progressHUD
                if !accomplishedQuests.isEmpty {
                    accomplishedStrip
                }
            }
            .padding(28)
        }
    }

    @ViewBuilder
    private var cardBackground: some View {
        switch theme {
        case .obsidianNoir:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.045, green: 0.05, blue: 0.07),
                        Color(red: 0.085, green: 0.095, blue: 0.13),
                        Color(red: 0.055, green: 0.06, blue: 0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [
                        Color(red: 0.89, green: 0.78, blue: 0.56).opacity(0.20),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.86, y: 0.12),
                    startRadius: 10,
                    endRadius: 310
                )
                RadialGradient(
                    colors: [
                        Color(red: 0.40, green: 0.55, blue: 0.70).opacity(0.10),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.10, y: 0.92),
                    startRadius: 10,
                    endRadius: 260
                )
            }

        case .calacattaEditorial:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.975, green: 0.962, blue: 0.935),
                        Color(red: 0.945, green: 0.924, blue: 0.885),
                        Color(red: 0.968, green: 0.952, blue: 0.922)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [
                        Color(red: 0.84, green: 0.71, blue: 0.46).opacity(0.20),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.85, y: 0.14),
                    startRadius: 10,
                    endRadius: 300
                )
            }

        case .alpineGlass:
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.03, green: 0.11, blue: 0.16),
                        Color(red: 0.06, green: 0.23, blue: 0.28),
                        Color(red: 0.10, green: 0.34, blue: 0.35),
                        Color(red: 0.05, green: 0.16, blue: 0.22)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [
                        Color(red: 0.45, green: 0.92, blue: 0.84).opacity(0.24),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.18, y: 0.18),
                    startRadius: 15,
                    endRadius: 300
                )
                RadialGradient(
                    colors: [
                        Color(red: 0.98, green: 0.78, blue: 0.50).opacity(0.22),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.88, y: 0.82),
                    startRadius: 10,
                    endRadius: 280
                )
            }
        }
    }

    private var editorialHeader: some View {
        HStack(alignment: .center) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text("Pfad")
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(theme.primaryText)
                Text("/pfaːt/")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(theme.secondaryText)
            }

            Spacer()

            HStack(spacing: 8) {
                if let goal {
                    Text("LV. \(goal.level) · \(goal.levelTitle.uppercased())")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(theme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(theme.surfaceFill, in: Capsule())
                        .overlay(Capsule().strokeBorder(theme.borderStroke, lineWidth: 1))
                }

                Text(stampLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(theme.secondaryText)
            }
        }
    }

    private var heroShowcase: some View {
        let frameHeight: CGFloat = isSquare
            ? (accomplishedQuests.isEmpty ? 228 : 168)
            : (accomplishedQuests.isEmpty ? 316 : 254)

        return ZStack(alignment: .bottomLeading) {
            Group {
                if let screenshotImage {
                    Image(nsImage: screenshotImage)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: frameHeight)
                        .clipped()
                } else {
                    // Editorial crest placeholder when no screenshot has been attached yet
                    ZStack {
                        LinearGradient(
                            colors: [
                                theme.surfaceFill.opacity(1.5),
                                theme.accent.opacity(0.14)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        VStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(theme.accent.opacity(0.18))
                                    .frame(width: 58, height: 58)
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 28))
                                    .foregroundStyle(theme.accent)
                            }
                            Text("MILESTONE ACCOMPLISHED")
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .tracking(1.8)
                                .foregroundStyle(theme.accent)
                            Text("Attach a screenshot to showcase your work here")
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: frameHeight)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(theme.borderStroke, lineWidth: 1.2)
            )
            .shadow(color: .black.opacity(theme == .calacattaEditorial ? 0.14 : 0.35), radius: 16, x: 0, y: 8)

            // Subtle legibility scrim if caption is shown over screenshot
            if screenshotImage != nil && caption != nil {
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.68)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                .frame(height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            // Verified Accomplished Badge (Top-Left Overlay)
            VStack {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("ACCOMPLISHED")
                            .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                            .tracking(1.0)
                    }
                    .foregroundStyle(theme == .calacattaEditorial ? Color.white : Color.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(theme.accent, in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 6, x: 0, y: 2)

                    Spacer()
                }
                Spacer()

                if let caption, !caption.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "quote.opening")
                            .font(.system(size: 9))
                            .foregroundStyle(theme.secondaryAccent)
                        Text(caption)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(screenshotImage != nil ? Color.white : theme.primaryText)
                            .lineLimit(2)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(screenshotImage != nil ? Color.black.opacity(0.45) : theme.surfaceFill)
                    )
                }
            }
            .padding(12)
        }
        .frame(height: frameHeight)
    }

    private var questTitleSection: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let goalTitle = goal?.title, !goalTitle.isEmpty {
                Text(goalTitle.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(theme.accent)
                    .lineLimit(1)
            }

            Text(quest.title)
                .font(.system(size: isSquare ? 21 : 24, weight: .bold, design: .rounded))
                .foregroundStyle(theme.primaryText)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var progressHUD: some View {
        VStack(spacing: 9) {
            // Quest Progress Bar
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("\(completedCount) / \(totalCount) Quests Accomplished")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                    Spacer()
                    Text("\(completionPercent)%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.accent)
                }

                GeometryReader { barGeo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(theme.primaryText.opacity(0.12))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [theme.accent, theme.secondaryAccent],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, barGeo.size.width * completionFraction))
                    }
                }
                .frame(height: 6)
            }

            // XP Progress Bar
            if let goal {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Level \(goal.level) · \(goal.levelTitle)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(theme.secondaryText)
                        Spacer()
                        Text("\(goal.xp) / \(goal.nextLevelXp) XP")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.secondaryText)
                    }

                    GeometryReader { xpGeo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(theme.primaryText.opacity(0.09))
                            Capsule()
                                .fill(theme.accent.opacity(0.85))
                                .frame(width: max(6, xpGeo.size.width * goal.xpFraction))
                        }
                    }
                    .frame(height: 4)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(theme.surfaceFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(theme.borderStroke, lineWidth: 1)
        )
    }

    private var accomplishedStrip: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("MOMENTUM LOG")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.3)
                .foregroundStyle(theme.secondaryText)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                alignment: .leading,
                spacing: 6
            ) {
                ForEach(accomplishedQuests.prefix(4)) { item in
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(theme.accent)
                        Text(item.title)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(theme.primaryText.opacity(0.92))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(theme.surfaceFill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
        }
    }
}
