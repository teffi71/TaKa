import SwiftUI
import PDFKit
import TaKaCore

/// Two-step editor for imported PDFs: name and grid, then pick the areas
/// in reading order. Each area becomes one page of the card.
struct ImportEditorView: View {
    @EnvironmentObject private var library: CardLibrary
    @Environment(\.theme) private var theme

    let session: ImportSession

    @State private var title: String
    @State private var grid: GridChoice
    @State private var items: [CropItem]
    @State private var step: Int
    @State private var pageIndex = 0
    @State private var lastTouched: Int?
    @State private var dragRect: CGRect?
    @State private var document: PDFDocument?
    @State private var thumbnails: [Int: UIImage] = [:]
    @State private var working = false
    /// The order suggestion that was applied last, shown in the hint box.
    @State private var suggested: SheetOrderMode?

    private let selectionBlue = Color(hex: 0x2B5CD6)

    init(session: ImportSession) {
        self.session = session
        _title = State(initialValue: session.title)
        _grid = State(initialValue: session.layout?.grid ?? .fourByTwo)
        _items = State(initialValue: session.layout?.items ?? [])
        _step = State(initialValue: session.layout == nil ? 1 : 2)
    }

    private var pageCount: Int { document?.pageCount ?? 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if step == 1 {
                        stepOne
                    } else {
                        stepTwo
                    }
                }
                .padding(16)
            }
            .background(theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(step == 1 ? Text("Add card") : Text("Select areas"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if step == 2 && session.layout == nil {
                        Button("Back") { step = 1 }
                    } else {
                        Button("Cancel") { library.cancelImport(session) }
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text(verbatim: "\(step)/2")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                        .accessibilityLabel(Text("Step \(step) of 2"))
                }
            }
            .safeAreaInset(edge: .bottom) {
                primaryButton
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(theme.background)
            }
        }
        .task {
            if document == nil {
                document = PDFDocument(url: session.originalURL)
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: Step 1: name and grid

    private var stepOne: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Card name")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
                TextField("Card name", text: $title)
                    .font(.headline)
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(selectionBlue, lineWidth: 1.5))
                Text("Suggested from the file name. You can rename it later with a long press.")
                    .font(.caption)
                    .foregroundStyle(theme.secondaryText)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("How is the page divided?")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
                Picker("Grid", selection: $grid) {
                    ForEach(GridChoice.allCases) { choice in
                        Text(verbatim: choice.label).tag(choice)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: grid) { items = [] }
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Preview · page \(pageIndex + 1) of \(max(pageCount, 1))")
                        .font(.footnote.weight(.semibold))
                    Spacer()
                    pageStepper
                }
                .foregroundStyle(theme.secondaryText)
                pagePreview(interactive: false)
                (grid == .free
                     ? Text("In the next step, draw a frame around each area with your finger.")
                     : Text("The blue lines show where the page will be cut."))
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryText)
            }
            .padding(14)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    // MARK: Step 2: select areas

    private var stepTwo: some View {
        VStack(alignment: .leading, spacing: 14) {
            hintText
                .font(.subheadline)
                .foregroundStyle(theme.isNight ? theme.text : theme.infoText)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.infoBackground, in: RoundedRectangle(cornerRadius: 14))

            if pageCount > 1 {
                HStack {
                    Text("Page \(pageIndex + 1) of \(pageCount) · \(selectedCount(on: pageIndex)) selected")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                    pageStepper
                }
            }

            pagePreview(interactive: true)
                .padding(12)
                .background(theme.card, in: RoundedRectangle(cornerRadius: 18))

            HStack(spacing: 8) {
                toolButton("Rotate", systemImage: "rotate.right") { rotateLast() }
                    .disabled(lastTouched == nil)
                if grid != .free {
                    orderMenu
                }
                toolButton("Clear", systemImage: "trash") {
                    items = []
                    lastTouched = nil
                    suggested = nil
                }
                .disabled(items.isEmpty)
            }

            if !items.isEmpty {
                orderStrip
            }

            Text("Result: \(items.count) pages · sharp when zoomed · searchable")
                .font(.subheadline)
                .foregroundStyle(theme.secondaryText)
                .frame(maxWidth: .infinity)
        }
    }

    private var hintText: Text {
        if grid == .free {
            return Text("Draw a frame around each area, in the order you want to read them. Tap a frame to remove it.")
        }
        if suggested != nil {
            return Text("Order suggested, duplicates left out. Check the numbers. Tap an area to add or remove it.")
        }
        return Text("Tap the areas in the order you want to read them. Leave out duplicates.")
    }

    private func toolLabel(_ title: LocalizedStringKey, systemImage: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.title3)
            Text(title)
                .font(.footnote.weight(.semibold))
        }
        .frame(maxWidth: .infinity, minHeight: 60)
        .background(theme.card, in: RoundedRectangle(cornerRadius: 14))
        .foregroundStyle(theme.text)
    }

    private func toolButton(_ title: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            toolLabel(title, systemImage: systemImage)
        }
        .buttonStyle(.plain)
    }

    private var orderMenu: some View {
        Menu {
            Button { applySuggestion(.automatic) } label: {
                Label("Automatic", systemImage: "wand.and.stars")
            }
            Button { applySuggestion(.printed) } label: {
                Label("As printed", systemImage: "text.justify.left")
            }
            Button { applySuggestion(.longEdge) } label: {
                Label("Double-sided, long edge", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
            }
            Button { applySuggestion(.shortEdge) } label: {
                Label("Double-sided, short edge", systemImage: "arrow.up.and.down.righttriangle.up.righttriangle.down")
            }
        } label: {
            toolLabel("Order", systemImage: "list.number")
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Suggests the reading order and leaves out duplicate copies."))
    }

    /// The selected areas in reading order, as small previews. Tap one to show its page.
    private var orderStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Reading order")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.secondaryText)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        Button {
                            pageIndex = item.page
                            lastTouched = index
                        } label: {
                            VStack(spacing: 4) {
                                Group {
                                    if let image = preview(of: item) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                    } else {
                                        Color.gray.opacity(0.2)
                                    }
                                }
                                .frame(width: 64, height: 86)
                                .background(Color.white)
                                .modifier(NightPDFModifier(active: theme.isNight))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .overlay(RoundedRectangle(cornerRadius: 4)
                                    .stroke(item.page == pageIndex ? selectionBlue : theme.separator,
                                            lineWidth: item.page == pageIndex ? 2 : 1))
                                Text(verbatim: "\(index + 1)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(theme.text)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Page \(index + 1), from sheet \(item.page + 1)"))
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(12)
        .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private var pageStepper: some View {
        HStack(spacing: 4) {
            Button {
                pageIndex = max(pageIndex - 1, 0)
            } label: {
                Image(systemName: "chevron.left").frame(width: 36, height: 36)
            }
            .disabled(pageIndex == 0)
            .accessibilityLabel(Text("Previous page"))
            Button {
                pageIndex = min(pageIndex + 1, max(pageCount - 1, 0))
            } label: {
                Image(systemName: "chevron.right").frame(width: 36, height: 36)
            }
            .disabled(pageIndex >= pageCount - 1)
            .accessibilityLabel(Text("Next page"))
        }
    }

    private var primaryButton: some View {
        Button {
            if step == 1 && grid != .whole {
                step = 2
                if items.isEmpty && grid != .free {
                    applySuggestion(.automatic)
                }
            } else {
                finish()
            }
        } label: {
            HStack {
                if working { ProgressView().tint(.white) }
                (step == 1 && grid != .whole ? Text("Next: select areas") : Text("Done"))
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(canContinue ? selectionBlue : Color.gray, in: Capsule())
            .foregroundStyle(.white)
        }
        .disabled(!canContinue || working)
    }

    private var canContinue: Bool {
        guard pageCount > 0 else { return false }
        if step == 1 { return true }
        return !items.isEmpty
    }

    // MARK: Page preview with cells

    @ViewBuilder
    private func pagePreview(interactive: Bool) -> some View {
        if let image = thumbnail(pageIndex) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity)
                .modifier(NightPDFModifier(active: theme.isNight))
                .overlay {
                    GeometryReader { geo in
                        cellsOverlay(size: geo.size, interactive: interactive)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 200)
        }
    }

    @ViewBuilder
    private func cellsOverlay(size: CGSize, interactive: Bool) -> some View {
        let page = pageIndex
        ZStack(alignment: .topLeading) {
            if grid == .free {
                if interactive {
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(drawGesture(size: size))
                }
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    if item.page == page {
                        cellView(rect: item.rect, size: size, number: index + 1, rotation: item.rotation,
                                 selected: true, dimmed: false, interactive: interactive) {
                            items.remove(at: index)
                            lastTouched = nil
                        }
                    }
                }
                if let drag = dragRect {
                    Rectangle()
                        .stroke(selectionBlue, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        .frame(width: drag.width * size.width, height: drag.height * size.height)
                        .offset(x: drag.minX * size.width, y: drag.minY * size.height)
                }
            } else {
                ForEach(Array(grid.cells.enumerated()), id: \.offset) { _, cell in
                    let index = items.firstIndex { $0.matches(page: page, rect: cell) }
                    cellView(rect: cell,
                             size: size,
                             number: index.map { $0 + 1 },
                             rotation: index.map { items[$0].rotation } ?? 0,
                             selected: index != nil,
                             dimmed: interactive && index == nil && !items.isEmpty,
                             interactive: interactive) {
                        toggle(page: page, cell: cell)
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    /// One area on the page. It is placed with `position` (not `offset`), so the
    /// tap area really sits where the cell is drawn.
    private func cellView(rect: CGRect, size: CGSize, number: Int?, rotation: Int, selected: Bool, dimmed: Bool,
                          interactive: Bool, action: @escaping () -> Void) -> some View {
        ZStack {
            Rectangle()
                .fill(dimmed ? Color.black.opacity(0.35) : Color.clear)
            Rectangle()
                .stroke(selectionBlue, style: StrokeStyle(lineWidth: selected ? 3 : 1.5, dash: selected ? [] : [6, 4]))
            if let number {
                HStack(spacing: 2) {
                    Text(verbatim: "\(number)")
                    if rotation != 0 {
                        Image(systemName: "rotate.right")
                            .font(.caption2)
                    }
                }
                .font(.headline.weight(.heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(minWidth: 34, minHeight: 34)
                .background(selectionBlue, in: Capsule())
                .overlay(Capsule().stroke(.white, lineWidth: 2))
            }
        }
        .frame(width: rect.width * size.width, height: rect.height * size.height)
        .contentShape(Rectangle())
        .onTapGesture {
            guard interactive else { return }
            action()
        }
        .allowsHitTesting(interactive)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(number.map { Text("Area selected as page \($0)") } ?? Text("Area not selected"))
        .accessibilityAddTraits(.isButton)
        .position(x: rect.midX * size.width, y: rect.midY * size.height)
    }

    private func drawGesture(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                dragRect = normalizedRect(from: value.startLocation, to: value.location, in: size)
            }
            .onEnded { value in
                let rect = normalizedRect(from: value.startLocation, to: value.location, in: size)
                dragRect = nil
                guard rect.width > 0.03, rect.height > 0.03 else { return }
                items.append(CropItem(page: pageIndex, rect: rect))
                lastTouched = items.count - 1
            }
    }

    private func normalizedRect(from a: CGPoint, to b: CGPoint, in size: CGSize) -> CGRect {
        guard size.width > 0, size.height > 0 else { return .zero }
        let x0 = min(max(min(a.x, b.x) / size.width, 0), 1)
        let y0 = min(max(min(a.y, b.y) / size.height, 0), 1)
        let x1 = min(max(max(a.x, b.x) / size.width, 0), 1)
        let y1 = min(max(max(a.y, b.y) / size.height, 0), 1)
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    // MARK: Actions

    /// Fills the selection with a suggested order (see `SheetOrder`).
    private func applySuggestion(_ mode: SheetOrderMode) {
        guard let document, grid != .free else { return }
        var cells: [SheetCell] = []
        var rects: [CGRect] = []
        for pageNumber in 0..<document.pageCount {
            guard let page = document.page(at: pageNumber) else { continue }
            for (index, cell) in grid.cells.enumerated() {
                let text = page.selection(for: PDFCropper.pageRect(for: cell, in: page))?.string ?? ""
                cells.append(SheetCell(page: pageNumber,
                                       row: index / grid.columns,
                                       column: index % grid.columns,
                                       text: text))
                rects.append(cell)
            }
        }
        let order = SheetOrder.suggest(cells, columns: grid.columns, rows: grid.rows, mode: mode)
        items = order.map { CropItem(page: cells[$0].page, rect: rects[$0]) }
        lastTouched = nil
        suggested = mode
        if let first = items.first {
            pageIndex = first.page
        }
    }

    /// The area of the page thumbnail that an item covers, turned like the item.
    private func preview(of item: CropItem) -> UIImage? {
        guard let image = thumbnail(item.page), let cg = image.cgImage else { return nil }
        let width = CGFloat(cg.width), height = CGFloat(cg.height)
        let rect = CGRect(x: item.rect.minX * width, y: item.rect.minY * height,
                          width: item.rect.width * width, height: item.rect.height * height).integral
        guard let cropped = cg.cropping(to: rect) else { return nil }
        let orientation: UIImage.Orientation
        switch PDFCropper.normalizedRotation(item.rotation) {
        case 90: orientation = .right
        case 180: orientation = .down
        case 270: orientation = .left
        default: orientation = .up
        }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: orientation)
    }

    private func toggle(page: Int, cell: CGRect) {
        if let index = items.firstIndex(where: { $0.matches(page: page, rect: cell) }) {
            items.remove(at: index)
            lastTouched = nil
        } else {
            items.append(CropItem(page: page, rect: cell))
            lastTouched = items.count - 1
        }
    }

    private func rotateLast() {
        guard let index = lastTouched, items.indices.contains(index) else { return }
        items[index].rotation = (items[index].rotation + 90) % 360
    }

    private func selectedCount(on page: Int) -> Int {
        items.filter { $0.page == page }.count
    }

    private func finish() {
        working = true
        let layout: CropLayout
        if grid == .whole {
            layout = CropLayout(grid: .whole,
                                items: (0..<pageCount).map { CropItem(page: $0, rect: CGRect(x: 0, y: 0, width: 1, height: 1)) })
        } else {
            layout = CropLayout(grid: grid, items: items)
        }
        library.finishImport(session, title: title, layout: layout)
        working = false
    }

    private func thumbnail(_ index: Int) -> UIImage? {
        if let cached = thumbnails[index] { return cached }
        guard let page = document?.page(at: index) else { return nil }
        let image = PDFCropper.thumbnail(of: page)
        DispatchQueue.main.async { thumbnails[index] = image }
        return image
    }
}

/// How PDFs and pictures are shown in night mode.
enum NightPDFStyle: String, CaseIterable, Identifiable {
    /// White paper becomes black, dark text becomes bright.
    case inverted
    /// The page stays as printed, but grey and dim.
    case dimmed

    var id: String { rawValue }

    var label: LocalizedStringKey {
        switch self {
        case .inverted: return "Inverted"
        case .dimmed: return "Dimmed"
        }
    }
}

/// Night mode for PDF content. The app-wide night overlay then tints it red.
///
/// Inverted: grey, inverted, then a curve that keeps text bright and pushes
/// mid-tones (coloured boxes, which would glow) towards black:
/// out = 1.3 × in − 0.345, so text ≈ 0.95, coloured fills ≈ 0.0–0.3, paper = 0.
///
/// Dimmed: grey at 55 % brightness, not inverted. Better for pages with a lot
/// of colour or white text on coloured boxes, because contrasts stay as printed.
struct NightPDFModifier: ViewModifier {
    let active: Bool
    @AppStorage(Prefs.nightPDFStyle) private var styleRaw = NightPDFStyle.inverted.rawValue

    // Explicit, because the private setting would make the automatic initializer private.
    init(active: Bool) {
        self.active = active
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        if active {
            if NightPDFStyle(rawValue: styleRaw) == .dimmed {
                content
                    .grayscale(1)
                    .colorMultiply(Color(white: 0.55))
            } else {
                content
                    .grayscale(1)
                    .colorInvert()
                    .brightness(-0.15)
                    .contrast(1.3)
            }
        } else {
            content
        }
    }
}
