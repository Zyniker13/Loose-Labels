# Loose Labels

The labels have fallen off the paint cans. A daily color puzzle in two halves, for iPhone, iPad, and Mac.

- **Read.** Nine cans, nine loose labels, and seven or so slips of paper. Every slip is true, and exactly one arrangement fits them all.
- **Write.** A second shelf has its labels on. Choose from fourteen true slips and send a telegram that would let a stranger label the shelf. You pay by the word, and the goal is the cheapest telegram possible.

A finished telegram becomes a twelve-character code for a friend. There is no server and no account.

The names and paints come from Robert Ridgway's *Color Standards and Color Nomenclature* (Washington, 1912).

## Layout

| Path | Contents |
| --- | --- |
| `Sources/LabelsCore` | The rules, puzzle generator, telegram codes, and lesson. No Apple frameworks, so it builds and tests on Linux. |
| `Sources/labels-tool` | A command line tool that prints and checks puzzles |
| `Packages/ColorBook` | The color names and color math. A copy of a shared package: never edit it here. |
| `App` | The SwiftUI app and its tests. XcodeGen makes the project from `App/project.yml`, and `App/Config` holds the signing settings. |
| `docs/DESIGN.md` | The rules in full, and why they are as they are |

## Commands

```sh
scripts/test-core.sh          # rules, tests, and a check of forty days of puzzles (Linux or Mac)
scripts/test-app.sh iphone    # the app and its tests; also ipad, or mac (needs Xcode and XcodeGen)
scripts/test-app.sh store-iphone    # App Store screenshots; also store-ipad
swift run -c release labels-tool day 1
```

## Web Pages

This game has no public web page yet. When it gets one, list its address here (one line for each site that has a page). Update every page on the list whenever a release or another change that visitors can see goes public. That includes its release notes.
