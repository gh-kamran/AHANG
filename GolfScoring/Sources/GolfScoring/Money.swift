import Foundation

public enum Money {
    public static let maxCentsPerPoint = 100_000

    /// "$4.00"
    public static func plain(_ cents: Int) -> String {
        let cents = abs(cents)
        let remainder = cents % 100
        return "$\(cents / 100).\(remainder < 10 ? "0" : "")\(remainder)"
    }

    /// "+$4.00", "-$4.00" or "$0.00"
    public static func signed(_ cents: Int) -> String {
        (cents > 0 ? "+" : cents < 0 ? "-" : "") + plain(cents)
    }

    /// Reads a typed amount such as "0.50", ".5", "$1" or "0,50".
    /// Returns nil unless it is between one cent and $1,000.
    public static func parseCents(_ text: String) -> Int? {
        let cleaned = text.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: ".")
        let parts = cleaned.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count),
              parts.allSatisfy({ $0.allSatisfy { ("0"..."9").contains($0) } }),
              parts.contains(where: { !$0.isEmpty }),
              parts[0].count <= 4
        else { return nil }
        let fraction = parts.count == 2 ? parts[1] : ""
        guard fraction.count <= 2 else { return nil }
        let dollars = Int(parts[0]) ?? 0
        let cents = Int(fraction.padding(toLength: 2, withPad: "0", startingAt: 0)) ?? 0
        let total = dollars * 100 + cents
        return (1...maxCentsPerPoint).contains(total) ? total : nil
    }
}
