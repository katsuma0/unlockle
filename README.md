# Unlockle

Your apps stay locked until you've done your daily puzzles. Pick the apps that eat your mornings, pick the games that count, and Unlockle keeps the first shut until you've finished the second.

iPhone only, iOS 17+. Built with SwiftUI and Apple's Screen Time frameworks (FamilyControls, ManagedSettings, DeviceActivity).

## Setup

You need a Mac with Xcode 15 or newer and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The project file isn't checked in; it's generated from `project.yml`.

```bash
brew install xcodegen
```

```bash
make project
```

That writes `Unlockle.xcodeproj`. Open it, or run the tests straight from the terminal:

```bash
make test
```

which is the same as:

```bash
xcodegen generate && xcodebuild test -scheme Unlockle -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Signing

Open `project.yml` and change two things under `settings.base`:

- `UNLOCKLE_BUNDLE_PREFIX`: your own reverse-DNS prefix, like `com.yourname`. Every bundle ID and the App Group (`group.<prefix>.unlockle`) come from it.
- `DEVELOPMENT_TEAM`: your team ID.

Then run `make project` again.

**Running on your own phone:** a free personal team works. Xcode's automatic signing adds the Family Controls (development) capability and registers the App Group for you. Screen Time features only work on a real device, not in the Simulator.

**Shipping to the App Store or TestFlight:** you need the Family Controls *distribution* entitlement, and Apple has to grant it. Request it from the Family Controls entitlement page in your developer account, for the app and for every extension bundle ID. Until Apple says yes, you can't distribute it.

## How it fits together

| Target | What it does |
| --- | --- |
| `Unlockle` | The app. Onboarding, Today screen, Settings. |
| `UnlockleShareExtension` | Shows up in the share sheet. Parses the result you shared and clears the shields on the spot if that's enough. |
| `UnlockleMonitor` | DeviceActivity monitor. Re-locks at local midnight and when an emergency unlock runs out. |
| `UnlockleShieldConfig` | The lock screen you see when you open a blocked app. |
| `UnlockleTests` | Unit tests for parsers, date math, unlock rules, midnight reset, and emergency unlocks. |

All targets share state through the App Group's `UserDefaults` (see `Shared/Core/StateStore.swift`) and one named `ManagedSettingsStore` called `unlockle`, so the app, the share extension, and the monitor never disagree about what's locked.

Code layout:

- `Shared/Core`: plain Foundation. Models, parsers, date math, the `UnlockleEngine`, and the `ShieldController` protocol with a mock. This is what the tests compile, which is why they run fine in the Simulator.
- `Shared/Platform`: the real `ManagedShieldController` and `DeviceActivityScheduler`. Only used on device.

## Verified vs Honor games

**Verified** games have a parser. You tap Share when you finish and pick Unlockle, or copy the result and tap **Paste result**. Both run the same code.

| Game | What it reads | Puzzle number check |
| --- | --- | --- |
| Wordle | `Wordle 1,628 4/6` (`X/6` is a loss) | #0 = 2021-06-19, plus or minus a day |
| Connections | `Puzzle #N` and the grid. 4 one-color rows means solved. | #1 = 2023-06-12, plus or minus a day |
| Strands | `Strands #N` and the emoji rows. Sharing means you finished. | #1 = 2024-03-04, plus or minus a day |
| The Mini | `I solved the M/D/YYYY New York Times Mini Crossword in m:ss!` | The date has to be today |

The epoch dates are pinned in `Shared/Core/PuzzleCalendar.swift` and checked in the tests against known puzzles (Wordle #1000 on 2024-03-15, Connections #100 on 2023-09-19, Strands #200 on 2024-09-19 and #669 on 2026-01-01).

**Honor** games (Spelling Bee, Letter Boxed, Tiles, Sudoku, Pips, The Crossword) get an "I finished it" switch. We trust you.

## Adding a game parser

Say you want to verify Pips.

1. Make sure the game has a case in `NYTGame` (`Shared/Core/NYTGame.swift`). Pips already does.
2. Write a parser in `Shared/Core/Parsers/`:

   ```swift
   struct PipsParser: GameResultParser {
       let game = NYTGame.pips
       var calendar = PuzzleCalendar()

       func parse(_ text: String, now: Date) -> ParseResult {
           // Use ShareText.clean / ShareText.firstMatch / NumberedPuzzleCheck.
           // Return .solved, .failed, .wrongDay, or .notRecognized.
       }
   }
   ```

3. Add it to `ParserRegistry.make(calendar:)`. That's it. The game flips from Honor to Verified everywhere.
4. Add tests with real share text: solved, failed (if the game has losses), wrong day, and junk.

If a share format changes and you're not sure the parser still gets it right, set `var isReliable: Bool { false }` on it with a TODO. The game falls back to Honor until you fix it, and nobody gets stuck.

## Settings worth knowing

- **Unlock rule:** All selected games (the default) or any one.
- **Losses count:** off by default. Turn it on and an `X/6` still opens things up.
- **Emergency unlock:** hold the button for 10 seconds and everything opens for 15 minutes. You get 2 in any rolling 7 days. A DeviceActivity schedule re-locks when it runs out, and the app double-checks every time it opens.

## Known limits

- **The shield button can't open Unlockle.** Apple doesn't let a shield action launch the containing app, so the button just closes the shield. You open Unlockle yourself.
- **Screen Time doesn't work in the Simulator.** The picker shows nothing useful and shields don't apply. The onboarding screen has a Simulator-only skip button so you can poke around the UI.
- **The midnight re-lock depends on iOS.** DeviceActivity monitors run when the system says so; they're usually on time, but if one's late, opening the app re-locks right away because stale progress is ignored.
- **Share formats can change without warning.** The parsers are forgiving about spacing, commas, and extra lines, but a real format change needs a code update.
- **The Mini date is strict.** It's checked against your local date. If you solve tomorrow's Mini the night before, it won't count today.
- **Wordle, Connections, and Strands accept a day either side** so time zones don't trip you up. That means yesterday's puzzle shared just after midnight still counts.
- **It's your phone.** You can always turn off Screen Time access in iOS Settings. Unlockle is a nudge, not a jail.
