import SwiftUI
import TaKaCore

/// Spells a word with the BOS table or ICAO/NATO.
struct SpellerView: View {
    @Environment(\.theme) private var theme
    @AppStorage(Prefs.spellerTable) private var tableRaw = Speller.Table.bos.rawValue
    @State private var word = ""
    @State private var copied = 0
    @FocusState private var focused: Bool

    private var table: Speller.Table { Speller.Table(rawValue: tableRaw) ?? .bos }
    private var items: [Speller.Item] { Speller.spell(word, table: table) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Spelling table", selection: $tableRaw) {
                    Text("Domestic (BOS)").tag(Speller.Table.bos.rawValue)
                    Text("ICAO/NATO").tag(Speller.Table.icao.rawValue)
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Word or name")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)
                    TextField("e.g. Hildesheim", text: $word)
                        .font(.title3.weight(.semibold))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focused)
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .background(theme.card, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.toolAccent, lineWidth: 1.5))
                }

                if !items.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                            HStack(spacing: 14) {
                                Text(verbatim: item.key)
                                    .font(.headline.weight(.heavy))
                                    .foregroundStyle(theme.toolAccent)
                                    .frame(minWidth: 40, minHeight: 34)
                                    .background(theme.iconBackground(theme.toolAccent), in: RoundedRectangle(cornerRadius: 10))
                                Text(verbatim: item.word ?? "–")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(theme.text)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 5)
                        }
                    }
                    .padding(.vertical, 8)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 18))

                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("To read out")
                                .font(.caption.weight(.bold))
                                .textCase(.uppercase)
                                .foregroundStyle(theme.heroSecondary)
                            Text(verbatim: Speller.spoken(items))
                                .font(.body)
                                .foregroundStyle(theme.heroText)
                                .textSelection(.enabled)
                        }
                        Spacer(minLength: 0)
                        Button {
                            UIPasteboard.general.string = Speller.spoken(items)
                            copied += 1
                        } label: {
                            Image(systemName: "doc.on.doc")
                                .frame(width: 44, height: 44)
                                .background(theme.heroText.opacity(0.15), in: Circle())
                        }
                        .foregroundStyle(theme.heroText)
                        .accessibilityLabel(Text("Copy"))
                    }
                    .padding(16)
                    .background(theme.heroBackground, in: RoundedRectangle(cornerRadius: 18))
                } else {
                    Text("Type a word. Each letter appears with its spelling word.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .padding(16)
        }
        .background(theme.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Spelling helper")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
        .onAppear { focused = true }
    }
}

/// Converts a date to a DTG and a DTG back to plain words.
struct DTGCalculatorView: View {
    @Environment(\.theme) private var theme
    @State private var date = Date()
    @State private var style: DTGStyle = .local
    @State private var input = ""
    @State private var copied = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("Date → DTG")
                    VStack(alignment: .leading, spacing: 12) {
                        DatePicker("Date and time", selection: $date)
                        Picker("Format", selection: $style) {
                            ForEach(DTGStyle.allCases, id: \.self) { s in
                                Text(s.label).tag(s)
                            }
                        }
                        .pickerStyle(.segmented)
                        HStack {
                            Text(verbatim: DTG.format(date, style: style))
                                .font(.system(size: 30, weight: .bold, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .textSelection(.enabled)
                            Spacer()
                            Button {
                                UIPasteboard.general.string = DTG.format(date, style: style)
                                copied += 1
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel(Text("Copy"))
                        }
                    }
                    .foregroundStyle(theme.text)
                    .padding(16)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
                }

                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("DTG → plain words")
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("e.g. 121530Adec26", text: $input)
                            .font(.system(size: 22, weight: .semibold, design: .monospaced))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(.horizontal, 14)
                            .frame(height: 50)
                            .background(theme.background, in: RoundedRectangle(cornerRadius: 12))
                        result
                    }
                    .padding(16)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
                }

                Text("Without a zone letter the DTG is read as local time of this device.")
                    .font(.footnote)
                    .foregroundStyle(theme.secondaryText)
            }
            .padding(16)
        }
        .background(theme.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("DTG calculator")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: copied)
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.footnote.weight(.bold))
            .textCase(.uppercase)
            .tracking(0.8)
            .foregroundStyle(theme.secondaryText)
            .padding(.horizontal, 4)
    }

    @ViewBuilder
    private var result: some View {
        let trimmed = input.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            Text("Enter a DTG with 6, 11 or 12 characters.")
                .font(.subheadline)
                .foregroundStyle(theme.secondaryText)
        } else {
            switch Result(catching: { try DTG.parse(trimmed) }) {
            case .success(let parsed):
                if let moment = DTG.date(of: parsed) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: moment.formatted(date: .complete, time: .shortened))
                            .font(.headline)
                            .foregroundStyle(theme.text)
                        if let offset = parsed.zoneOffsetSeconds {
                            Text("Zone \(String(parsed.zone ?? "Z")): UTC\(Self.offsetText(offset)) · shown in your local time")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondaryText)
                        } else if parsed.month == nil {
                            Text("Short form: month and year assumed to be the current ones.")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                } else {
                    Label("This date does not exist.", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(theme.warningText)
                }
            case .failure(let error):
                Label(Self.message(for: error), systemImage: "exclamationmark.triangle")
                    .foregroundStyle(theme.warningText)
            }
        }
    }

    static func offsetText(_ seconds: Int) -> String {
        let hours = seconds / 3600
        return hours == 0 ? "" : (hours > 0 ? "+\(hours)" : "\(hours)")
    }

    static func message(for error: Error) -> LocalizedStringKey {
        switch error as? DTGParseError {
        case .invalidMonth: return "Unknown month. Use English abbreviations: jan … dec."
        case .invalidValue: return "Day, hour or minute is out of range."
        default: return "Format not recognised. Example: 121530dec26"
        }
    }
}

/// Three short pages shown on first launch.
struct OnboardingView: View {
    @Environment(\.theme) private var theme
    @State private var page = 0
    let onDone: () -> Void

    private struct Item {
        let icon: String
        let title: LocalizedStringKey
        let text: LocalizedStringKey
    }

    private let items: [Item] = [
        Item(icon: "rectangle.stack.fill",
             title: "Pocket cards, always with you",
             text: "Spelling alphabets, tactical time, radio procedure and knots – offline on your phone. Every card names its sources."),
        Item(icon: "hand.tap.fill",
             title: "Turning pages",
             text: "Tap the left or right edge or swipe. Tap the middle for full screen. Pinch to change the text size."),
        Item(icon: "star.fill",
             title: "Favorites and your own cards",
             text: "Tap the star to keep a page at the top. Use + to add PDFs, such as THW pocket cards, and split them into single cards.")
    ]

    var body: some View {
        VStack(spacing: 20) {
            TabView(selection: $page) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 18) {
                        Image(systemName: item.icon)
                            .font(.system(size: 54, weight: .semibold))
                            .foregroundStyle(theme.isNight ? theme.text : Color(hex: 0x2B5CD6))
                            .frame(width: 110, height: 110)
                            .background(theme.card, in: Circle())
                        Text(item.title)
                            .font(.title2.weight(.bold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.text)
                        Text(item.text)
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(theme.secondaryText)
                    }
                    .padding(.horizontal, 28)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            Button {
                if page < items.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    onDone()
                }
            } label: {
                (page < items.count - 1 ? Text("Next") : Text("Let's go"))
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(theme.isNight ? theme.card : Color(hex: 0x2B5CD6), in: Capsule())
                    .foregroundStyle(theme.isNight ? theme.text : .white)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .padding(.top, 24)
        .background(theme.background.ignoresSafeArea())
        .presentationDetents([.large])
    }
}
