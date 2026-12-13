import SwiftUI
import PDFKit

/// Shows an imported PDF one page at a time. Pinch zoom and swiping come from
/// PDFKit; tapping the left/right edge turns the page, the middle toggles full screen.
struct PDFPagerView: UIViewRepresentable {
    let url: URL
    @Binding var page: Int
    /// Night style, or nil outside night mode. Decides the background around the page.
    let nightStyle: NightPDFStyle?
    let onCenterTap: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.document = PDFDocument(url: url)
        view.displayMode = .singlePage
        view.displayDirection = .horizontal
        view.usePageViewController(true, withViewOptions: nil)
        view.autoScales = true
        applyBackground(to: view)

        if let document = view.document, document.pageCount > 0,
           let start = document.page(at: min(max(page, 0), document.pageCount - 1)) {
            view.go(to: start)
        }

        NotificationCenter.default.addObserver(context.coordinator,
                                               selector: #selector(Coordinator.pageChanged(_:)),
                                               name: .PDFViewPageChanged,
                                               object: view)

        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coordinator.tapped(_:)))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        view.addGestureRecognizer(tap)

        context.coordinator.pdfView = view
        return view
    }

    /// The night filter is applied on top of this view, so the background must be
    /// chosen to end up black: white when the page gets inverted, black when it is dimmed.
    private func applyBackground(to view: PDFView) {
        switch nightStyle {
        case .inverted:
            view.backgroundColor = .white
            view.pageShadowsEnabled = false
        case .dimmed:
            view.backgroundColor = .black
            view.pageShadowsEnabled = false
        case nil:
            view.backgroundColor = .systemBackground
            view.pageShadowsEnabled = true
        }
    }

    func updateUIView(_ view: PDFView, context: Context) {
        context.coordinator.parent = self
        applyBackground(to: view)
        guard let document = view.document,
              let current = view.currentPage else { return }
        if document.index(for: current) != page, let target = document.page(at: page) {
            view.go(to: target)
        }
    }

    static func dismantleUIView(_ view: PDFView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: PDFPagerView
        weak var pdfView: PDFView?

        init(parent: PDFPagerView) {
            self.parent = parent
        }

        @objc func pageChanged(_ notification: Notification) {
            guard let view = pdfView,
                  let document = view.document,
                  let current = view.currentPage else { return }
            let index = document.index(for: current)
            if parent.page != index {
                DispatchQueue.main.async { self.parent.page = index }
            }
        }

        @objc func tapped(_ recognizer: UITapGestureRecognizer) {
            guard let view = pdfView else { return }
            let x = recognizer.location(in: view).x
            let width = view.bounds.width
            let edge = min(width * 0.22, 90)
            if x < edge {
                if view.canGoToPreviousPage { view.goToPreviousPage(nil) }
            } else if x > width - edge {
                if view.canGoToNextPage { view.goToNextPage(nil) }
            } else {
                parent.onCenterTap()
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }
}
