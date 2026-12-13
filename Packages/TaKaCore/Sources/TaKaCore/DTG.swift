import Foundation

/// How the date-time group ("taktische Zeit") is written.
public enum DTGStyle: String, CaseIterable, Sendable {
    /// Local time without zone letter, e.g. `121530dec26` (TThhmmMMMJJ).
    case local
    /// Local time with military zone letter, e.g. `121530Adec26` (TThhmmZMMMJJ).
    case localWithZone
    /// UTC with zone letter Z, e.g. `121430Zdec26`.
    case utc
}

public enum DTG {
    /// Month abbreviations: English, three letters, lower case.
    public static let months = ["jan", "feb", "mar", "apr", "may", "jun",
                                "jul", "aug", "sep", "oct", "nov", "dec"]

    /// Military time zone letter for a whole-hour UTC offset.
    /// A–I = UTC+1…+9, K–M = UTC+10…+12 (J is not used), N–Y = UTC−1…−12, Z = UTC.
    /// Returns nil for offsets that are not whole hours or out of range.
    public static func zoneLetter(forOffsetSeconds seconds: Int) -> Character? {
        guard seconds % 3600 == 0 else { return nil }
        let hours = seconds / 3600
        let scalarValue: Int
        switch hours {
        case 0:
            return "Z"
        case 1...9:
            scalarValue = 64 + hours        // A = 65
        case 10...12:
            scalarValue = 65 + hours        // K = 75 (skips J)
        case -12 ... -1:
            scalarValue = 77 - hours        // N = 78 for −1, Y = 89 for −12
        default:
            return nil
        }
        guard let scalar = UnicodeScalar(scalarValue) else { return nil }
        return Character(scalar)
    }

    public static func format(_ date: Date, style: DTGStyle, timeZone: TimeZone = .current) -> String {
        let zone: TimeZone
        if style == .utc {
            zone = TimeZone(secondsFromGMT: 0) ?? timeZone
        } else {
            zone = timeZone
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let c = calendar.dateComponents([.day, .hour, .minute, .month, .year], from: date)

        let dayTime = pad(c.day) + pad(c.hour) + pad(c.minute)
        let monthIndex = min(max((c.month ?? 1) - 1, 0), 11)
        let monthYear = months[monthIndex] + pad((c.year ?? 0) % 100)

        switch style {
        case .local:
            return dayTime + monthYear
        case .localWithZone:
            let letter = zoneLetter(forOffsetSeconds: zone.secondsFromGMT(for: date)).map { String($0) } ?? ""
            return dayTime + letter + monthYear
        case .utc:
            return dayTime + "Z" + monthYear
        }
    }

    static func pad(_ value: Int?) -> String {
        let n = value ?? 0
        return n < 10 ? "0\(n)" : "\(n)"
    }
}
