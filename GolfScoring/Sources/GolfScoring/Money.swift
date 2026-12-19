public enum Money {
    /// The point value goes up and down by this much, and can't go below it.
    public static let pointValueStep = 25
    public static let maxCentsPerPoint = 100_000
    /// The Stableford pot goes up and down by $5, and can't go below it.
    public static let potStep = 500
    public static let maxPot = 100_000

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

    /// The next point value up or down. An in-between amount goes to the nearest step that way.
    public static func stepPointValue(_ cents: Int, up: Bool) -> Int {
        step(cents, by: pointValueStep, max: maxCentsPerPoint, up: up)
    }

    /// The next Stableford pot up or down, in the same way.
    public static func stepPot(_ cents: Int, up: Bool) -> Int {
        step(cents, by: potStep, max: maxPot, up: up)
    }

    private static func step(_ cents: Int, by size: Int, max top: Int, up: Bool) -> Int {
        let steps = up ? cents / size + 1 : (cents - 1) / size
        return min(max(steps * size, size), top)
    }
}
