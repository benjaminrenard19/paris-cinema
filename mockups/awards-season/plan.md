# Awards season on stage: César & Oscars

A stage like December's for the two ceremonies: a countdown calendar, a ballot of your picks for
every prize, your friends' picks next to yours, and your score in the month and year recaps.
Edit this file as we go.

## Decisions (16 Dec 2026)

| | Choice |
|---|---|
| César calendar | from **nomination day** (22 Jan) to the ceremony (25 Feb): 35 doors |
| Oscars calendar | from the day after the César (26 Feb) to the ceremony (14 Mar): 17 doors |
| Nomination day | a notification on each one (21 Jan Oscars, 22 Jan César): "the list is out, check it" |
| Categories | **every** category (César 24, Oscars 24) |
| Friends | **now**: friends' ballots, a friends' tournament with a recap |
| "Should win" | yes, one tap: ● will win, ♥ should win, on the same row |
| Compare | will win vs should win, you vs each friend, prize by prize |
| Sources | several, cross-checked (below) |
| Stage | themed for each month, made to be shared: César in black and bronze, Oscars in gold and red |
| Recaps | an awards page in the February (César) and March (Oscars) stories, and in the year story |
| Films to see | showing in Paris **and** on French streaming platforms |

## 2027 dates (read from data, updated each year)

| | Nominations | Ceremony | Ballot locks (Paris time) |
|---|---|---|---|
| César, 52nd (Olympia) | Fri 22 Jan | Thu 25 Feb | 21:00 on 25 Feb |
| Oscars, 99th (Dolby Theatre) | Thu 21 Jan | Sun 14 Mar | 00:00 on 15 Mar (4 pm in LA) |

## Data: `scripts/awards.py` → `data/awards.json`

- **Sources, cross-checked.** Each source is turned into Wikidata ids (films, people, prizes), so they can be compared whatever the language:
  1. Wikipedia in the ceremony's language (Oscars: English, César: French): the main list
  2. Wikipedia in the other language: the second opinion
  3. Wikidata's "nominated for" and "award received" statements for the ceremony
- A nominee is **confirmed** when 2 sources list it. Unconfirmed nominees and nominees missing from the main list go into `data/awards-review.md` for you to check.
- A winner is published when 2 sources agree, or from the main list alone 3 hours after the ceremony starts.
- Each film gets its AlloCiné id (Wikidata), so it is matched to the app's films (poster, ratings, showtimes); otherwise it is matched on title and year.
- French streaming (JustWatch): subscription, free, rent or buy, with links; a poster when the app has none.
- Run each morning with the rest of the data, and every hour on ceremony nights.
- `python3 scripts/awards.py --year 2026` rebuilds last season (real nominees and winners), to test the app.

## App

1. **Stage and calendar** (`AwardsSeason.swift`, `AwardsStage.swift`, `AwardsCalendar.swift`)
   - The stage mood is `.cesar` or `.oscars` between those dates. César: black velvet, bronze compressions, a gold "52". Oscars: a red carpet, spotlights sweeping, gold statuettes, falling gold glitter.
   - Back wall: one door a day, the last one is the ceremony.
   - Behind each door: a nominated film (its nominations, showing in Paris / on a platform), or a fact about the ceremony (30 for each, in English and French). Every 7th door: "your ballot".
   - Each door shares as a story picture in the season's colours.
   - Debug: `SLOTH_AWARDS=cesar:12` (door 12 of the César), `SLOTH_AWARDS_FILE=/path/awards.json`.
2. **Ballot** (`AwardsBallot.swift`): every category; tap a row for ● will win, tap ♥ for should win. Locks at the ceremony. Score = right "will win" picks.
3. **Friends** (`AwardsFriends.swift`): your ballot is published at `ballots/<your id>/<ceremony>`; friends' ballots are read from there. Tournament ranking, prize-by-prize comparison (will vs should), and a shareable recap.
4. **Films to see**: nominated films showing in Paris, then on platforms, with ✓ for the ones you've seen.
5. **Notifications**: nomination day (check the list), the day before the ceremony (fill your ballot), the morning after (your score).
6. **Recaps**: an awards page in the month story (February / March) and the year story.
7. **What's new** (`WhatsNew.swift`, `whats-new.json`): a note and a picture after each update; `release.sh` refuses a build without a new note.

## To do outside the app

- Deploy `database.rules.json` (new `ballots` node) to Firebase.
- Ceremony nights: run `scripts/awards.py` every hour from the ceremony start.
