import SwiftUI
import PDFKit

/// Shows an imported PDF one page at a time. Pinch zoom and swiping come from
/// PDFKit; tapping the left/right edge turns the page, the middle toggles full screen.
struct PDFPagerView: UIViewRepresentable {
    let url: URL
    @Binding var page: Int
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
        view.backgroundColor = .systemBackground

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

    func updateUIView(_ view: PDFView, context: Context) {
        context.coordinator.parent = self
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
