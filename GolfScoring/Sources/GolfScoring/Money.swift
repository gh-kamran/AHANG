public enum Money {
    /// The point value goes up and down by this much, and can't go below it.
    public static let pointValueStep = 25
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

    /// The next point value up or down. An in-between amount goes to the nearest step that way.
    public static func stepPointValue(_ cents: Int, up: Bool) -> Int {
        let steps = up ? cents / pointValueStep + 1 : (cents - 1) / pointValueStep
        return min(max(steps * pointValueStep, pointValueStep), maxCentsPerPoint)
    }
}
