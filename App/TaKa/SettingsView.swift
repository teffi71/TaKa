import SwiftUI
import TaKaCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: CardLibrary

    @AppStorage(Prefs.showDTG) private var showDTG = true
    @AppStorage(Prefs.dtgStyle) private var dtgStyleRaw = DTGStyle.local.rawValue
    @AppStorage(Prefs.keepAwake) private var keepAwake = false
    @AppStorage(Prefs.rememberLast) private var rememberLast = true
    @AppStorage(Prefs.textScale) private var textScale = 1.0
    @AppStorage(Prefs.favorites) private var favoritesRaw = ""
    @AppStorage(Prefs.appearance) private var appearanceRaw = Appearance.system.rawValue
    @AppStorage(Prefs.onboardingDone) private var onboardingDone = false
    @AppStorage(Prefs.nightPDFStyle) private var nightPDFStyleRaw = NightPDFStyle.inverted.rawValue
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Appearance", selection: $appearanceRaw) {
                        ForEach(Appearance.allCases, id: \.self) { appearance in
                            Text(appearance.label).tag(appearance.rawValue)
                        }
                    }
                    Picker("Night view of PDFs", selection: $nightPDFStyleRaw) {
                        ForEach(NightPDFStyle.allCases) { style in
                            Text(style.label).tag(style.rawValue)
                        }
                    }
                } footer: {
                    Text("Night mode tints everything red so your eyes stay adapted to the dark. For your own PDFs, \"Inverted\" turns white paper black; \"Dimmed\" keeps the page as printed and works better with a lot of colour.")
                }

                Section {
                    Toggle("Show DTG clock", isOn: $showDTG)
                    Picker("Format", selection: $dtgStyleRaw) {
                        ForEach(DTGStyle.allCases, id: \.self) { style in
                            Text(style.label).tag(style.rawValue)
                        }
                    }
                    .disabled(!showDTG)
                } header: {
                    Text("DTG clock")
                } footer: {
                    Text("Tip: tap the clock in the card list to change the format, hold it to copy the DTG.")
                }

                Section("Reading") {
                    Toggle("Keep screen on while reading", isOn: $keepAwake)
                    Toggle("Remember last card", isOn: $rememberLast)
                    VStack(alignment: .leading) {
                        Text("Text size")
                        Slider(value: $textScale, in: 0.7...2.5)
                    }
                    Button("Reset text size") { textScale = 1.0 }
                }

                Section {
                    ForEach(0..<FavoriteSlots.count, id: \.self) { slot in
                        favoriteRow(slot)
                    }
                } header: {
                    Text("Favorites")
                } footer: {
                    Text("Open a card page and tap the star to save it as a favorite.")
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    Button("Show introduction again") {
                        dismiss()
                        onboardingDone = false
                    }
                    if let url = URL(string: "https://github.com/teffi71/TaKa") {
                        Link("Source code on GitHub", destination: url)
                    }
                    Text("Not an official app of the THW or any other organisation. The cards do not replace training. Check the content against your current regulations.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(theme.isNight ? .hidden : .automatic)
            .background(theme.isNight ? Color.black : Color.clear)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func favoriteRow(_ slot: Int) -> some View {
        let slots = FavoriteSlots.decode(favoritesRaw)
        let fav = slots[slot]
        let favCard = fav.flatMap { library.card(withID: $0.cardID) }
        return HStack {
            Circle()
                .fill(favCard.map { theme.accent($0.category) } ?? Color.secondary.opacity(0.3))
                .frame(width: 12, height: 12)
            if let fav, let card = favCard {
                let pageTitle = card.pages.indices.contains(fav.page) ? card.pages[fav.page].title : ""
                Text(verbatim: "\(card.title) – \(pageTitle)")
                    .lineLimit(1)
            } else {
                Text("No favorite")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if fav != nil {
                Button(role: .destructive) {
                    var updated = slots
                    updated[slot] = nil
                    favoritesRaw = FavoriteSlots.encode(updated)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text("Remove favorite"))
            }
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? version : "\(version) (\(build))"
    }
}
