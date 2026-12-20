/// "1 pt", "0 pts", "12 pts": a points total with the right word.
public func pointsText(_ points: Int) -> String {
    abs(points) == 1 ? "\(points) pt" : "\(points) pts"
}
