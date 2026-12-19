import Testing
@testable import GolfScoring

@Suite struct MoneyTests {
    @Test func exampleFromTheRules() {
        var round = makeRound()
        round.play(1, [4, 4, 6, 6])
        let board = Scoreboard(round)
        #expect(board.netCents == [400, 400, -400, -400])
        #expect(board.payments.count == 2)
    }

    @Test func pointValueChangesMoney() {
        var round = makeRound()
        round.play(1, [4, 4, 6, 6])
        round.centsPerPoint = 125
        #expect(Scoreboard(round).netCents == [1000, 1000, -1000, -1000])
    }

    @Test func headToHeadCoversSixPairs() {
        var round = makeRound()
        round.play(1, [3, 4, 5, 6])
        let pairs = Scoreboard(round).headToHead
        #expect(pairs.map(\.points) == [2, 4, 6, 2, 4, 2])
        #expect(pairs.map(\.cents) == [100, 200, 300, 100, 200, 100])
    }

    @Test(arguments: [
        ([0, 0, 0, 0], 0),
        ([500, -500, 0, 0], 1),
        ([400, 400, -400, -400], 2),
        ([600, -600, 200, -200], 2),
        // Paying largest first without grouping would take three here.
        ([500, 300, -500, -300], 2),
        ([600, 200, -200, -600], 2),
        ([900, -300, -300, -300], 3),
        ([700, 100, -300, -500], 3),
        ([300, 300, 300, -900], 3),
        // Six people: 5 pairs with 5 and 2+3 pairs with 4+1.
        ([400, 100, 500, -500, -200, -300], 4),
    ])
    func fewestPayments(net: [Int], count: Int) {
        let payments = Settlement.payments(netCents: net)
        #expect(payments.count == count)
        #expect(payments.allSatisfy { $0.cents > 0 && $0.from != $0.to })
        expectSettled(net, payments)
    }

    /// Compares with an independent search over every possible set of point totals.
    @Test func alwaysSettlesWithTheMinimum() {
        for a in -6...6 {
            for b in -6...6 {
                for c in -6...6 {
                    let net = [a, b, c, -(a + b + c)]
                    let payments = Settlement.payments(netCents: net)
                    expectSettled(net, payments)
                    #expect(payments.count == bruteForceMinimum(net))
                }
            }
        }
    }

    private func expectSettled(_ net: [Int], _ payments: [Payment]) {
        var balance = net
        for payment in payments {
            balance[payment.from] += payment.cents
            balance[payment.to] -= payment.cents
        }
        #expect(balance.allSatisfy { $0 == 0 })
    }

    /// Moves each balance in turn onto someone else and keeps the shortest route to zero.
    private func bruteForceMinimum(_ net: [Int]) -> Int {
        guard let i = net.firstIndex(where: { $0 != 0 }) else { return 0 }
        return net.indices.filter { $0 > i && net[$0] != 0 }.map { j in
            var next = net
            next[j] += next[i]
            next[i] = 0
            return 1 + bruteForceMinimum(next)
        }.min()!
    }

    @Test func formatting() {
        #expect(Money.signed(400) == "+$4.00")
        #expect(Money.signed(-1205) == "-$12.05")
        #expect(Money.signed(0) == "$0.00")
    }

    @Test(arguments: [
        (25, 50, 25), (50, 75, 25), (100, 125, 75),
        // Amounts typed in earlier versions.
        (30, 50, 25), (10, 25, 25),
        (100_000, 100_000, 99_975),
    ])
    func pointValueSteps(cents: Int, up: Int, down: Int) {
        #expect(Money.stepPointValue(cents, up: true) == up)
        #expect(Money.stepPointValue(cents, up: false) == down)
    }

    @Test(arguments: [(500, 1000, 500), (1000, 1500, 500), (600, 1000, 500), (100, 500, 500)])
    func potSteps(cents: Int, up: Int, down: Int) {
        #expect(Money.stepPot(cents, up: true) == up)
        #expect(Money.stepPot(cents, up: false) == down)
    }

    @Test func pointValueStartsAtTwentyFiveCents() {
        #expect(Round().centsPerPoint == 25)
    }
}
