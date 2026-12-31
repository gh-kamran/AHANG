<p align="center">
  <img src="AHangGolf/Assets.xcassets/Logo.imageset/Logo@2x.png" width="200" alt="AHANG Golf Games logo: a golf ball under a flag, with dollar bills in the sky">
</p>

# AHANG Golf Games

An iPhone app that keeps score for golf side games. Enter each hole's par and
scores, and it works out the points, the presses and who owes whom.

**[Get it on the App Store](https://apps.apple.com/us/app/ahang-golf-games-scorecard/id6848854722)** (free, iOS 26 or later)

<p align="center">
  <img src="AppStore/screenshots/6.9in-1320x2868/1-games.png" width="200" alt="Choosing the main game">
  <img src="AppStore/screenshots/6.9in-1320x2868/4-hole.png" width="200" alt="Scoring a hole">
  <img src="AppStore/screenshots/6.9in-1320x2868/5-standings.png" width="200" alt="Standings with bar charts">
  <img src="AppStore/screenshots/6.9in-1320x2868/6-results.png" width="200" alt="Final results showing who pays whom">
</p>

## Games

Choose one main game:

| Game | How a hole is scored |
|---|---|
| **4-man 12 point scotch** | By net score: 6, 4, 2 and 0 points |
| **3-man 9 point scotch** | By net score: 5, 3 and 1 points |
| **2-man team 6 point scotch** | Low man 2, low team total 2, proximity 1, birdie 1. Win all four for an umbrella, worth 12 |

In the first two games, tied golfers split the points for their places. In the
team game, ties win nothing.

You can add **Stableford** as a second game, played individually or as teams.
It uses net scores: double bogey or worse 0, bogey 1, par 2, birdie 3, eagle 4.
It pays by place, or the winner takes the pot.

## Features

- Every golfer starts at par, so you only change the scores that differ.
- Handicap strokes are marked on the holes where they fall, with a check at the
  end that everyone got the right number.
- A press or re-press doubles the points to the end of the nine. A roll or
  re-roll doubles them for one hole.
- Standings show points, money and head-to-head results as you play.
- Final results show who pays whom, and you can text them to the group.
- Finished rounds are kept under Past rounds.

The app has no accounts, ads or tracking, and doesn't connect to the internet.
Everything stays on your phone. It only keeps score: it never handles money.

## Build it

You need a Mac with Xcode 27 or later.

1. Open `AHangGolf.xcodeproj`.
2. Choose an iPhone simulator and press Run.

To run it on your own iPhone, change the team and bundle identifier under
**Signing & Capabilities** first.

The scoring rules are in a separate Swift package with its own tests:

```bash
cd GolfScoring && swift test
```

## Project layout

| Folder | What's in it |
|---|---|
| `AHangGolf/` | The SwiftUI app: screens, colors and saved rounds |
| `GolfScoring/` | The scoring rules and their unit tests |
| `AppStore/` | Store listing text, screenshots and the privacy and support page |

To add a game, write a type that follows the `GolfGame` protocol in
[GolfGame.swift](GolfScoring/Sources/GolfScoring/GolfGame.swift) and add a case
to `GameKind`.

## Privacy and support

See the [privacy policy and support page](https://claude.ai/artifact/Jrq43sRBgUAmQsYbUjiutb).

Developed by KH
