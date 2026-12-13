import Foundation

/// Spells a word with the German BOS table or the ICAO/NATO alphabet.
public enum Speller {

    public enum Table: String, CaseIterable, Sendable {
        case bos
        case icao
    }

    public struct Item: Hashable, Sendable {
        /// What is spelled, as shown: "A", "Ä", "Sch", "2".
        public let key: String
        /// The spoken word, e.g. "Anton". Nil if the table has no word for it.
        public let word: String?
    }

    /// BOS radio table (DIN 5009, 1983 edition), as used by the THW.
    public static let bos: [String: String] = [
        "a": "Anton", "ä": "Ärger", "b": "Berta", "c": "Cäsar", "ch": "Charlotte", "d": "Dora",
        "e": "Emil", "f": "Friedrich", "g": "Gustav", "h": "Heinrich", "i": "Ida", "j": "Julius",
        "k": "Kaufmann", "l": "Ludwig", "m": "Martha", "n": "Nordpol", "o": "Otto", "ö": "Ökonom",
        "p": "Paula", "q": "Quelle", "r": "Richard", "s": "Samuel", "sch": "Schule", "ß": "Eszett",
        "t": "Theodor", "u": "Ulrich", "ü": "Übermut", "v": "Viktor", "w": "Wilhelm", "x": "Xanthippe",
        "y": "Ypsilon", "z": "Zacharias",
        "0": "null", "1": "eins", "2": "zwo", "3": "drei", "4": "vier",
        "5": "fünf", "6": "sechs", "7": "sieben", "8": "acht", "9": "neun"
    ]

    /// ICAO/NATO spelling alphabet and ICAO number words.
    public static let icao: [String: String] = [
        "a": "Alfa", "b": "Bravo", "c": "Charlie", "d": "Delta", "e": "Echo", "f": "Foxtrot",
        "g": "Golf", "h": "Hotel", "i": "India", "j": "Juliett", "k": "Kilo", "l": "Lima",
        "m": "Mike", "n": "November", "o": "Oscar", "p": "Papa", "q": "Quebec", "r": "Romeo",
        "s": "Sierra", "t": "Tango", "u": "Uniform", "v": "Victor", "w": "Whiskey", "x": "X-ray",
        "y": "Yankee", "z": "Zulu",
        "0": "Zero", "1": "One", "2": "Two", "3": "Three", "4": "Four",
        "5": "Five", "6": "Six", "7": "Seven", "8": "Eight", "9": "Nine"
    ]

    /// ICAO has no umlauts: they are spelled as two letters (Ä = A E).
    static let icaoExpansions: [String: [String]] = [
        "ä": ["a", "e"], "ö": ["o", "e"], "ü": ["u", "e"], "ß": ["s", "s"]
    ]

    public static func spell(_ text: String, table: Table) -> [Item] {
        let chars = Array(text.lowercased())
        var items: [Item] = []
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c.isWhitespace || c == "-" || c == "." || c == "," {
                i += 1
                continue
            }
            switch table {
            case .bos:
                if i + 2 < chars.count, String(chars[i...(i + 2)]) == "sch" {
                    items.append(Item(key: "Sch", word: bos["sch"]))
                    i += 3
                    continue
                }
                if i + 1 < chars.count, String(chars[i...(i + 1)]) == "ch" {
                    items.append(Item(key: "Ch", word: bos["ch"]))
                    i += 2
                    continue
                }
                let key = String(c)
                items.append(Item(key: display(key), word: bos[key]))
            case .icao:
                let key = String(c)
                if let parts = icaoExpansions[key] {
                    for part in parts {
                        items.append(Item(key: display(part), word: icao[part]))
                    }
                } else {
                    items.append(Item(key: display(key), word: icao[key]))
                }
            }
            i += 1
        }
        return items
    }

    /// Words joined for reading out, e.g. "Heinrich – Ida – Ludwig".
    public static func spoken(_ items: [Item]) -> String {
        items.map { $0.word ?? $0.key }.joined(separator: " – ")
    }

    static func display(_ key: String) -> String {
        key == "ß" ? "ß" : key.uppercased()
    }
}
