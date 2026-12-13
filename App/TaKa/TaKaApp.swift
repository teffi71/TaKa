import SwiftUI

@main
struct TaKaApp: App {
    @StateObject private var library = CardLibrary()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .appAppearance()
                .background(KeyboardDismissInstaller())
                .onOpenURL { url in
                    // Files opened via "Open in…" / share sheet.
                    library.beginImport(from: url)
                }
        }
    }
}

/// Keys for values kept in UserDefaults.
enum Prefs {
    static let showDTG = "showDTG"
    static let dtgStyle = "dtgStyle"
    static let keepAwake = "keepAwake"
    static let rememberLast = "rememberLast"
    static let lastCardID = "lastCardID"
    static let lastPage = "lastPage"
    static let textScale = "textScale"
    static let favorites = "favorites"
    static let appearance = "appearance"
    static let onboardingDone = "onboardingDone"
    static let spellerTable = "spellerTable"
    static let nightPDFStyle = "nightPDFStyle"
}

/// Where the reader should open.
struct ReaderTarget: Hashable {
    let cardID: String
    let page: Int
}
