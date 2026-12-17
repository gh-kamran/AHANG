public struct Payment: Hashable, Sendable {
    public let from: Int
    public let to: Int
    public let cents: Int

    public init(from: Int, to: Int, cents: Int) {
        self.from = from
        self.to = to
        self.cents = cents
    }
}

public enum Settlement {
    /// The fewest payments that settle these balances, which must add up to zero.
    ///
    /// A group of k people whose balances cancel out needs at most k - 1 payments, so the
    /// minimum comes from splitting everyone into as many such groups as possible.
    public static func payments(netCents: [Int]) -> [Payment] {
        precondition(netCents.reduce(0, +) == 0, "Balances must add up to zero")
        let people = netCents.indices.filter { netCents[$0] != 0 }
        return largestSplit(people, netCents).flatMap { settle($0, netCents) }
    }

    private static func largestSplit(_ people: [Int], _ net: [Int]) -> [[Int]] {
        guard let first = people.first else { return [] }
        let others = people.dropFirst()
        var best: [[Int]] = []
        // Try every zero-sum group containing the first person, then split whoever is left.
        for mask in 0..<(1 << others.count) {
            var group = [first]
            var rest: [Int] = []
            for (bit, person) in others.enumerated() {
                if mask & (1 << bit) != 0 { group.append(person) } else { rest.append(person) }
            }
            guard group.reduce(0, { $0 + net[$1] }) == 0 else { continue }
            let split = [group] + largestSplit(rest, net)
            if split.count > best.count { best = split }
        }
        return best
    }

    /// Largest debtor pays largest creditor until the group is even.
    private static func settle(_ group: [Int], _ net: [Int]) -> [Payment] {
        var balance = Dictionary(uniqueKeysWithValues: group.map { ($0, net[$0]) })
        var payments: [Payment] = []
        while let from = group.min(by: { balance[$0]! < balance[$1]! }),
              let to = group.max(by: { balance[$0]! < balance[$1]! }),
              balance[from]! < 0 {
            let cents = min(-balance[from]!, balance[to]!)
            payments.append(Payment(from: from, to: to, cents: cents))
            balance[from]! += cents
            balance[to]! -= cents
        }
        return payments
    }
}
