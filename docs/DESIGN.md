# Design

## Read

Nine cans stand in a three-by-three block. Each label shows a name with its color word removed ("Mummy," not "Mummy Brown") and the kind of thing the name comes from. The slips are true, exactly one arrangement fits them all, and no slip is spare. Every puzzle has five to seven slips, and at least four of them are about the paint, so the shelf cannot be solved from positions alone.

Check works only on a full shelf. A wrong shelf shows which slips it breaks. A hint puts one right label on for good.

## Write

The player sees a labeled shelf and fourteen true slips, no more than three of one form. A telegram costs its word count as printed, so a two-word name costs more than a one-word name. Par is exact: the game counts the arrangements that fit each of the 16,384 possible telegrams. Shelves with a par above 48 words are thrown back.

A vague telegram is answered with another arrangement that fits it, the one with the fewest labels out of place. The day ends when the player matches par or stops at their best clear telegram.

## Fair to the Eye

A slip compares two cans only when they differ plainly, and it rules an arrangement out only when it is plainly false there. Every puzzle has one answer under that generous reading. The true arrangement also fits the strict reading, so careful and casual players reach the same answer.

| Comparison | Written when they differ by | Ignored when they differ by less than |
| --- | --- | --- |
| Lighter, darker | 6 points of lightness | 5 points |
| Bolder | 17 points of boldness | 12 points |

The points are the numbers the game prints on the cans: lightness from 0 to 100, and boldness from 0 to 100.

## Without Color Vision

Every slip about color depends only on lightness and boldness, never on hue. Settings can print both numbers on every can, and VoiceOver always reads them. The whole game can be played from those numbers.

## Days, Seeds, and Codes

Day 1 is 1 January 2027, on the player's own calendar date. A day's two puzzles come from two 32-bit seeds. A telegram code holds an edition (4 bits), the seed (32), the chosen slips (14), and a check (10). The receiving device rebuilds the shelf from the seed. All arithmetic behind a puzzle is on whole numbers, so every device builds the same one.

## Measured

`labels-tool audit` over days 1 to 60 and 1000 to 1059: every Read puzzle had seven slips, and four or five of them were about color. Pars ran from 32 to 48 words over six to eight slips. In 54 of the 120 only one telegram matched par, and in 42 two did. These are checks by program. How hard and how pleasant the puzzles feel still needs people.

## Age Check

State laws in the United States have apps ask the app store for a player's age range. The game asks Apple once at launch, through the public [bits-age-check](https://github.com/BITS-Freeware/bits-age-check) package, and only players whose App Store country is the United States can be asked. The answer changes nothing in the game, which has no servers, accounts, or age-limited content. The age range is never stored, sent, or logged.
