# Sloth Cinema 🦥

Every film released in Paris cinemas since January 2026, week by week, plus an iPhone app to browse them, keep favourites, plan your week at the cinema, and rate what you've seen.

- `data/`: the film database. There is one file per French cinema week (Wednesday to Tuesday) in `data/weeks/`, plus producers and synopses (`details.json`), showtimes (`showtimes.json`), links to official posters (`posters.json`) and the Paris cinemas the app lists (`cinemas.json`).
- `data/extras.json`: posters, critics and audience ratings, running times and producers (production companies, from each film's casting page: `python3 scripts/allocine.py producers 150`), read from AlloCiné's public pages by `scripts/allocine.py`.
- **Backfill, a week after release**: `python3 scripts/allocine.py backfill` looks again at every film released more than 7 days ago that still has no poster or no press or audience rating, reads its AlloCiné page (finding the film by its title and release date when it has no AlloCiné id yet) and adds what is there now. Films still missing something are tried again a week later, or a month later once they are three months old. It runs by itself, for up to 40 films, at the end of `python3 scripts/allocine.py theaters` every morning. Synopses can't be copied, so films a week old without one are listed in `data/synopses-todo.json` (with their AlloCiné page); the morning run writes each one in its own words, in English and French, into `data/details.json` (`synopsis`, `synopsisFr`), and the next backfill takes it off the list.
- `data/showtimes.json`: session times, refreshed every morning from two kinds of source:
  - the cinemas' own websites, by `python3 scripts/sessions.py sites`: UGC's 11 Paris cinemas (ugc.fr), the mk2 cinemas (mk2.com), Le Grand Rex, Le Grand Action, Le Balzac and Studio 28 from their pages, and Max Linder, Luminor, Le Louxor, Les 7 Parnassiens, Les 5 Caumartin, Elysées Lincoln, Épée de Bois, Les 3 Luxembourg, Nouvel Odéon and Publicis Cinémas by opening their pages in headless Chrome (they fill in the times in the browser). They list every day the cinema has published, normally up to next Tuesday (the new week comes out on Monday or Tuesday), plus special screenings further ahead. Every page is tried up to 5 times;
  - each cinema's public AlloCiné page, by `python3 scripts/allocine.py theaters` (71 cinemas and their codes in `data/theaters.json`, including the Latin Quarter independents, Pathé and Gaumont Disney Village), which gives today only: its coming days are closed to robots.
  Each session records its version when the source gives it: VF, VO or VOST (`"ver"` in `showtimes.json`).
- `data/repertory.json`: the classics and older films the independent cinemas show, found on their AlloCiné pages, with poster, year, director, running time, ratings and synopsis from each film's public page. They appear in the app's "Showing this week" list and in search, not in the weekly releases.
  Pathé, Le Champo, Reflet Médicis, Escurial, Saint-André des Arts and Christine load their times from booking services that can't be read page by page, so they come through AlloCiné (today only; the app says so). Past days are dropped.
- `data/home-films.json`: films to watch at home, every film from 1980 to now known in France, and the ones from 1930 to 1979 that a French platform has (subscription, free, rent or buy), with the platforms that have it in a subscription or for free (Netflix, Prime Video, Canal+, Disney+…), from TMDB's official API (whose French platforms come from JustWatch): `python3 scripts/tmdb.py`, with a free TMDB key in `TMDB_KEY` or `.tmdb-key` (not in git). It reads the newest year first and goes back to 1930, each year in popularity order; inside a year the most-watched films (IMDb votes) come first, and those with 150,000 votes or more are marked as blockbusters. Films the app already knows (this year's and `history.json`) keep their id. It runs every week (Wednesday morning) to see where each film is now: when a film arrives on a platform the day is kept (`n`), and `data/home-changes.json` lists that week's arrivals and departures. Running time, director, cast and IMDb id come from TMDB once per film (`data/home-tmdb-details.json`, not in git), IMDb ratings from IMDb's own ratings file every week, and production companies from Wikidata (TMDB's when Wikidata has none) (by IMDb id, cached in `data/home-wikidata.json`, not in git); films AlloCiné hasn't rated show their IMDb rating, or TMDB's when IMDb has none. Synopses are written in our own words, never copied: `data/home-synopses.json`, best-known films first, from the list in `data/home-synopses-todo.json` (40 more every week). Fetched years are kept in `data/home-years-tmdb/` (not in git). Films from the first, JustWatch-built catalogue keep their "jw…" id and platforms keep JustWatch's codes, so lists and "My platforms" carry over; new films are "tm…". `scripts/home.py` (JustWatch's public catalogue) still works and builds the same file when JustWatch answers. In the app: OTW at home › "Browse films since 1930, by platform", and search when adding a film to watch at home.
- `data/facts.json`: the "Did you know?" facts on the film pages, up to three per film, in English and French: `python3 scripts/facts.py`. Stories first, written in our own words in `data/facts-stories.json` for the best-known films (`--todo 40` lists the next ones to write; `--check` compares each story with the film's English Wikipedia page, whose passage must still be read: finding the words is not proof). Then prizes and nominations, the book or film it comes from, the real person it is about, budget and box office, and filming places, from Wikidata; a place, an author or a person says which other films of the app share it. Its lists of prizes have gaps, so the facts name prizes and never count them. The app has a copy built in and looks for a newer one once a day.
- `data/boxoffice.json`: France admissions week by week for each film (CBO Box-Office, from AlloCiné's public box-office pages), read by `python3 scripts/allocine.py boxoffice`. The app uses them for "early bird" stats: how early you saw a film compared with everyone in France.
- `data/paris-cinema.json`: everything combined into one file. This is the file the app downloads. It is built by `scripts/build.py`.
- `ParisCinema/` and `ParisCinema.xcodeproj`: the SwiftUI iPhone app.

Claude adds new weeks every Tuesday evening, once cinemas have published the new week's programme, and refreshes showtimes, posters, ratings, running times and producers every morning before 7. Listings come from AlloCiné's weekly release calendar. Synopses are short summaries in Claude's own words.

**Test accounts**: every simulator install of the app signs in to Firebase with its own anonymous account. When a Claude Code session in this folder ends, `scripts/clean_test_accounts.py` (a hook in `.claude/settings.json`) signs in as each simulator account and deletes its ratings, leaderboard entry, friend card, backup, ballots, mail and solo tournaments, then the account itself. Real iPhones are never touched; the ids in `scripts/human-accounts.json` are always kept. Log: `.git/sloth-cinema-clean.log`. Run it by hand with `--dry-run` to see what would go.

## The app

| Tab | What it does |
| --- | --- |
| **Films** | Opens on every film you can see this week (new releases and classics), starting at the filters. Scroll up for the stage and "This week"; switch to "Releases by week" to browse week by week, with a poster slideshow. Sort by name, critics, audience or average rating, or running time. Films you've seen can be hidden (My profile). Pull down to check for new films. |
| **Film page** | Poster, critics and audience ratings (with their average), synopsis, cast, producers, and links to the trailer (original version with French subtitles), AlloCiné and Paris showtimes. Tap the poster to see it full screen; tap or swipe for other posters, running time and ratings, the story, and the cast and producers. Mark the film as watched (any past date) and rate it out of 5. |
| **Plan to watch** | Choose the cinema, then the day (a green dot shows the days it plays there, or open the calendar), then the time. Each time shows VF, VO or VOST, with your preferred version first (or only, if it's a must). "Today at your cinemas" lists today's screenings at your starred cinemas. |
| **Invite** | From a film page or a plan in My week: a picture of the poster with the day, time and cinema, and "Would you join me…?" with the address, to send in Messages, WhatsApp or any app. |
| **Calendar** | In Settings, turn on "Save plans to my calendar" and pick a calendar. Confirmed plans are added, moved and removed automatically. For Google Calendar, add your Google account in iPhone Settings › Apps › Calendar › Calendar Accounts first. |
| **My week** | The week from Wednesday to Tuesday, day by day: which film, when and where. Add a film to any day, confirm provisional plans, and plan your favourites. |
| **Notifications** | After a confirmed plan, the app asks how the film was. Every week (Tuesday 20:00 by default, change it in Settings) a notification opens a slideshow of the new releases. For each of your cinemas (starring one adds it), choose Off, New films (a film you haven't seen starts there) or Film changes (for one-film cinemas like the Max Linder). |
| **My list** | Your favourites grouped by year. Tap a year to fold or unfold it; long years show 6 films and a "Show all" button. Each year shows films watched and, in brackets, watched plus still planned, for example 25 (28). |
| **Watched** | Your watched films by year, with ratings and your average. **Watched it again** on a film's page adds another viewing (day, cinema or home, who with) without touching the first; each viewing appears on its day in My films, the rating stays the film's (the latest), and a film seen before can go back on OTW at home to watch again. Add or edit films you saw elsewhere, with their poster. **Import from a screen recording**: record your screen while scrolling a list in another film app; the app reads each title, year and your stars on the phone, matches them with its films, and adds them without a cinema (you can add it later). |
| **Tutorial** | Shown on first launch, can be skipped at any time and shown again from Settings. |
| **Cinemas** | A map and a list of 80 Paris cinemas, with a search bar to add them to My cinemas. Tap a cinema for its films, sorted like the Films page, with the sessions left today; 🎉 when you've seen them all. |
| **Awards season** | From nomination day (22 January) the stage turns into the César, then the Oscars (from 26 February): a door a day until the ceremony (a nominated film or a story from the ceremony), a ballot for every prize (tap a nominee for who **will** win ●, the heart for who **should** ♥), the friends' tournament and a prize-by-prize comparison, and the nominated films to see in Paris or on French platforms. Picks lock when the show starts; winners and scores appear during the night. The ballot also goes into the monthly and yearly recaps. Also in Settings, under "César: calendar and ballot" (or Oscars). |
| **What's new** | After an update, a short note with a picture of each new feature, shown once. All of them stay in Settings › What's new. |

The app downloads `data/paris-cinema.json` from this repo when you open it, so new weeks appear without rebuilding the app. Your favourites and plans are saved on your phone. Two things leave it, under an anonymous id, and both can be turned off in Settings: your star ratings, for the average of Sloth Cinema users, and a weekly backup of your profile, which only your account can read.

## Install on your iPhone

You need a Mac with Xcode 16 or later, and an iPhone on iOS 17 or later.

1. Download this repo: **Code › Download ZIP**, then unzip it. Or clone it.
2. Open Xcode once, accept the extra components, and make sure **iOS** is installed. Add your Apple ID in **Xcode › Settings › Accounts**.
3. Double-click `ParisCinema.xcodeproj`. Click the blue **ParisCinema** project, select the **ParisCinema** target, open **Signing & Capabilities**, and choose your **Personal Team**.
   - If the bundle identifier is refused, change it to something unique.
4. Connect the iPhone with a cable and tap **Trust**. Turn on **Settings › Privacy & Security › Developer Mode**; the iPhone restarts.
5. Choose the iPhone in Xcode's device menu and press **▶**.
6. On the iPhone, go to **Settings › General › VPN & Device Management** and trust your developer certificate. Then open **Cinéma Paris**.

With a free Apple ID, the app stops opening after 7 days. Plug the iPhone in and press ▶ again; your lists are kept.

New versions of the app install themselves: every time you press ▶, Xcode first gets the latest version from GitHub (a pre-action in the shared "ParisCinema" scheme), keeping your signing team. If a build fails just after an update that added new files, press ▶ once more. The pre-action's log is `.git/sloth-cinema-pull.log`.

When the build is for an iPhone, a post-action then installs the same build on your other connected iPhones too (the names in `SLOTH_PHONES`, by default "iPhone de Ben" and "iPhone de Camille Devisme"; log in `.git/sloth-cinema-install.log`). Each one needs a cable, or the same Wi-Fi with **Connect via network** ticked, and must be unlocked.

If the folder is on a Desktop that iCloud syncs, right-click it in Finder and choose **Keep Downloaded**. Otherwise macOS can move git's files to iCloud when the disk is nearly full, and updates fail.

To update by hand instead:

```sh
cd ~/Desktop/paris-cinema && git pull --rebase --autostash
```

New films, posters and showtimes don't need Xcode at all: the app downloads them by itself.

### Automatic installs from the Mac

To have the Mac install each new version (and renew the free 7-day signing) without pressing ▶, run once in Terminal:

```sh
cd ~/Desktop/paris-cinema && git pull --rebase --autostash && bash scripts/mac/install-autoinstall.sh
```

Every hour, `scripts/mac/autoinstall.sh` pulls the repo and, when the app changed or every 5 days, builds it with `xcodebuild` and installs it with `xcrun devicectl`. It needs the Mac awake and logged in, Xcode signed in to your Apple ID, and the iPhone on a cable or on the same Wi-Fi with **Connect via network** ticked in **Xcode › Window › Devices and Simulators** (unlocked when the install runs). The log is in `~/Library/Logs/SlothCinema-autoinstall.log`. To stop it: `bash scripts/mac/install-autoinstall.sh --remove`.

To bring over the favourites, watched films and plans you made on the Claude page: on the page, tap **Export for iPhone app** and save the file to iCloud Drive. In the app, tap **⟳** on the Films tab and choose **Import**.

## Updating the data by hand

Edit or add a week file in `data/weeks/`, then run:

```sh
python3 scripts/build.py
```

The script rebuilds `data/paris-cinema.json` and the copy built into the app (`ParisCinema/paris-cinema.json`). Film IDs are `date_slug-of-title`, the same as on the Claude page, so favourites and ratings carry across.

### Awards (César and Oscars)

```sh
python3 scripts/awards.py
```

Fetches the nominees and winners of the coming César and Oscars from French and English Wikipedia and Wikidata, keeps only what the sources agree on, matches each film with the app's films (by AlloCiné id, then title and year) and adds where to stream it in France (JustWatch). It writes `data/awards.json` and the copy built into the app (`ParisCinema/awards.json`); the app downloads the new file at most every 20 minutes. Anything only one source has goes to `data/awards-review.md`, to check by hand. Run it on nomination day, then every hour on ceremony night so winners appear live (2027: César nominations 22 January, ceremony 25 February; Oscar nominations 21 January, ceremony 14 March, midnight Paris time).

Friends' ballots are stored in the shared database under `ballots/`: deploy `database.rules.json` before releasing.

Private tournaments live under `tournaments/` (readable only by those invited and the members) and `tournamentNames/` (one name per tournament): deploy `database.rules.json` before releasing. Invite links go through `docs/t.html`.

Film of the day with friends (`FilmDuo.swift`) lives under `duos/`, readable only by the people invited: a race (each plays their own game, tries shown live, a ranking of up to 9 players) or a game together (one shared board, live or turn by turn; finding it marks the day done for everyone, with no leaderboard points). Turn by turn, `f` holds who starts and each guess is written at its own place (`g/t000`, `t001`…), so a turn can't be taken twice: deploy `database.rules.json` before releasing. While the app is open, a film a friend adds to the board is announced. Friends are invited through a `d` note in their mailbox. There's no time limit to join: the game starts once everyone has answered, or when one of the players who are in goes ahead without the others (`v`, where only the first decision is accepted; the server refuses answers after it). Whoever started it can cancel, and a game nobody starts closes after a day. Everyone invited can write messages to the others (`c`), while waiting and while playing; they're announced while the app is open. Every phone works the outcome out from what the server holds. While the app is open the mailbox is read every 5 seconds; "Tell them first" shares a message and a link to the day (`guess.html?d=`) before the game starts. Deploy `database.rules.json` before releasing. `SLOTH_DEMO_DUO=1` (debug builds) plays it all against made-up friends without the server; `SLOTH_DEMO_DUO_INVITE=race|team` (with `SLOTH_DEMO_DUO_INVITE_AFTER=<seconds>`) has one invite you, `SLOTH_DEMO_DUO_ALL=1` makes everyone join and `SLOTH_DEMO_DUO_GO=1` or `SLOTH_DEMO_DUO_NO=1` makes the friend who invited you go ahead or cancel after 25 seconds.

Invitations also arrive as push notifications when the app is closed. The app registers with Apple once you have friends and allow notifications (`Push.swift`) and keeps its address in `push/<uid>` (`t` token, `e` prod or sandbox, `l` fr or en), which only the server reads. `functions/index.js` is the project's only server code: a Firebase function (Blaze plan, region europe-west1) that fires on each new `mail/` note and pushes the ones that are invitations the database confirms, not started yet and less than a day old. Deploy it with `scripts/deploy_functions.sh <APNs key ID>` (Node.js and `npx firebase-tools login` first; the .p8 key goes to Secret Manager, never the repo). The app doesn't show a pushed invitation twice when it then reads its mailbox.

### What's new after an update

Add an entry at the top of `ParisCinema/whats-new.json` (a new `id`, English and French text, an `image` from `Assets.xcassets`, and an optional `action`: `awards`). `scripts/release.sh` refuses to upload a build whose newest entry was already released, or whose picture is missing; `NO_NEWS=1 scripts/release.sh` skips the check for a fix-only build.

## Credits

- Film listings, ratings and poster links come from AlloCiné. The posters are loaded from AlloCiné's servers and are not stored in this repo.
- When AlloCiné has no poster, the app looks one up in Apple's iTunes film catalogue.
- The well-known cast, directors and producers on each film's page, with their photos, come from TMDB: `python3 scripts/people.py` (with a TMDB key) adds the new films to `data/people.json`, which the app downloads every other day. Run it after each week's new films, like `scripts/casts.py`. Films to watch at home need at least 1,000 IMDb votes; below that the page shows the listing's names, with a photo when the name is known.
- Everyone behind every film (whole cast, directors, producers, studios), for the search and the people pages, comes from TMDB: `python3 scripts/credits.py` (with a TMDB key) reads the new films and writes `data/credits.json`, which the app downloads once a week. The weekly refresh runs it.
- The studios' logos and the countries of origin on the film pages come from TMDB: `python3 scripts/studios.py` (with a TMDB key), after `scripts/credits.py`, writes `data/studios.json`, which the app downloads every other day. The logos are loaded from TMDB's servers.
- The original and French voices of the animated films' main characters: `python3 scripts/voices.py`, after `scripts/people.py`, writes `data/voices.json` from the films' French Wikipedia pages and TMDB.
- Full casts, for the actor stats and the cast of your year, come from TMDB: `python3 scripts/casts.py` (with a TMDB key) adds the new films to `data/casts.json`, which the app downloads once a day. Run it after each week's new films, once `scripts/home.py` has run. The photos on that page are loaded from TMDB's servers.
- Actors' photos in the film of the day come from TMDB (a few from Wikimedia Commons) and are loaded from their servers: `python3 scripts/guess_films.py faces` (with a TMDB key) adds the ones missing after a `build` brought in new actors.
- Awards nominees and winners come from Wikipedia and Wikidata; streaming offers in France from JustWatch.
- The sloth on the app icon is from [Twemoji](https://github.com/jdecked/twemoji), licensed under CC-BY 4.0.
