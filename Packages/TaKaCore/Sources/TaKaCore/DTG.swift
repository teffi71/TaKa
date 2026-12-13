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

// MARK: - Reading a DTG

public struct ParsedDTG: Equatable, Sendable {
    public let day: Int
    public let hour: Int
    public let minute: Int
    /// 1–12, nil for the short form TThhmm.
    public let month: Int?
    /// Four-digit year, nil for the short form.
    public let year: Int?
    /// Military zone letter, nil if none was given (local time).
    public let zone: Character?

    /// UTC offset of `zone` in seconds, nil if there is no zone letter.
    public var zoneOffsetSeconds: Int? {
        zone.flatMap { DTG.offsetSeconds(forZoneLetter: $0) }
    }
}

public enum DTGParseError: Error, Equatable {
    case invalidFormat
    case invalidMonth
    case invalidValue
}

extension DTG {

    /// UTC offset for a military zone letter (inverse of `zoneLetter`). J is not a valid letter.
    public static func offsetSeconds(forZoneLetter letter: Character) -> Int? {
        let upper = String(letter).uppercased()
        for hours in -12...12 {
            if let candidate = zoneLetter(forOffsetSeconds: hours * 3600), String(candidate) == upper {
                return hours * 3600
            }
        }
        return nil
    }

    /// Reads `TThhmm`, `TThhmmMMMJJ` or `TThhmmZMMMJJ`. Spaces are ignored, case does not matter.
    public static func parse(_ input: String) throws -> ParsedDTG {
        let s = Array(input.filter { !$0.isWhitespace }.lowercased())
        guard s.count >= 6, s.prefix(6).allSatisfy({ $0.isASCII && $0.isNumber }) else {
            throw DTGParseError.invalidFormat
        }
        let day = Int(String(s[0...1]))!
        let hour = Int(String(s[2...3]))!
        let minute = Int(String(s[4...5]))!
        guard (1...31).contains(day), (0...23).contains(hour), (0...59).contains(minute) else {
            throw DTGParseError.invalidValue
        }
        if s.count == 6 {
            return ParsedDTG(day: day, hour: hour, minute: minute, month: nil, year: nil, zone: nil)
        }

        var rest = Array(s[6...])
        var zone: Character? = nil
        if rest.count == 6, let first = rest.first, first.isLetter {
            guard offsetSeconds(forZoneLetter: first) != nil else { throw DTGParseError.invalidFormat }
            zone = zoneLetter(forOffsetSeconds: offsetSeconds(forZoneLetter: first) ?? 0)
            rest.removeFirst()
        }
        guard rest.count == 5,
              rest.prefix(3).allSatisfy({ $0.isLetter }),
              rest.suffix(2).allSatisfy({ $0.isASCII && $0.isNumber }) else {
            throw DTGParseError.invalidFormat
        }
        guard let monthIndex = months.firstIndex(of: String(rest.prefix(3))) else {
            throw DTGParseError.invalidMonth
        }
        let year = 2000 + Int(String(rest.suffix(2)))!
        return ParsedDTG(day: day, hour: hour, minute: minute, month: monthIndex + 1, year: year, zone: zone)
    }

    /// The moment a parsed DTG describes. Without zone letter it is read in `localTimeZone`.
    /// The short form uses the month and year of `reference`. Nil for impossible dates (31 Feb).
    public static func date(of dtg: ParsedDTG, localTimeZone: TimeZone = .current, reference: Date = Date()) -> Date? {
        let zone = dtg.zoneOffsetSeconds.flatMap { TimeZone(secondsFromGMT: $0) } ?? localTimeZone
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let ref = calendar.dateComponents([.year, .month], from: reference)
        var c = DateComponents()
        c.year = dtg.year ?? ref.year
        c.month = dtg.month ?? ref.month
        c.day = dtg.day
        c.hour = dtg.hour
        c.minute = dtg.minute
        guard let date = calendar.date(from: c) else { return nil }
        // Reject rollovers such as 31 Feb -> 3 Mar.
        let check = calendar.dateComponents([.day, .month], from: date)
        guard check.day == c.day, check.month == c.month else { return nil }
        return date
    }
}
