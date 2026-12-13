import SwiftUI
import UIKit

/// Closes the keyboard when the user taps anywhere outside a text field.
/// The recognizer sits on the window and never swallows taps, so buttons
/// and lists keep working normally.
final class KeyboardDismissRecognizer: UITapGestureRecognizer, UIGestureRecognizerDelegate {

    init() {
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(handleTap))
        cancelsTouchesInView = false
        delegate = self
    }

    @objc private func handleTap() {
        view?.endEditing(true)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var current = touch.view
        while let view = current {
            if view is UITextField || view is UITextView { return false }
            current = view.superview
        }
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }
}

/// Invisible helper that installs `KeyboardDismissRecognizer` on its window once.
struct KeyboardDismissInstaller: UIViewRepresentable {
    func makeUIView(context: Context) -> InstallerView {
        let view = InstallerView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: InstallerView, context: Context) {}

    final class InstallerView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window else { return }
            let installed = (window.gestureRecognizers ?? []).contains { $0 is KeyboardDismissRecognizer }
            if !installed {
                window.addGestureRecognizer(KeyboardDismissRecognizer())
            }
        }
    }
}
