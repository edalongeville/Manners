# Where this stands

Working notes. Not part of the shipped addon: `.pkgmeta` leaves it out. How to
work on the project: `CLAUDE.md`. How to release: `RELEASING.md`. The long
notes on every feature up to 1.11.36, with the questions only the game can
answer, are in `.claude/docs/status-history.md`. This file holds only what
stands now. Keep it short: what ships goes to the history file or away.

## Where I left off

*6 December 2026. Last release: 1.15.18. Master is eight commits ahead and not pushed; `menu-v2` holds the new menu (phases 1 to 10 built).*

- **In flight: the new options menu, for 1.15.19** (owner, 5 December: "the new menu must go in the next release,
  the very next one", everything in the mockup). The release and the CurseForge update wait for it. Worktree
  `Manners-wt-menu2`, branch `menu-v2` (master plus PRODUCT.md and DESIGN.md under `.agents/context/`). Phase 1
  (pages, names, sidebar) and Phase 2 (the style: flat frame 1100 x 720, DESIGN.md's palette and sizes, labelled
  switches, folds with a summary, Ctrl F, the gilt WindowDress retired) are built; Phase 3 (Home) carries the prompt card with Show the prompt and
  Move, Quick setup and the folds. Phase 4 (delayed tooltips and sub-menus) is built:
  a tooltip comes after one second of hover (`W.TIP_DELAY`, Widgets.lua), only adds (the layout's `tips`, or the desc),
  and is silent on what the page shows; Pets folds its long runs into sub-menu rows (`widget = "submenu"`, `KIND.submenu`)
  and greys what waits for a switch (`waiting = true`, reason "Waiting for the switch above"). Not done: tooltips on keyboard
  focus (the window never holds the keyboard while idle), sub-menus on pages other than Pets. Phase 5 (the Look studio)
  is built: Prompt look has eight tabs (Look, Colour, Text and words, Icon and key, Size and place, Alerts, Waiting list,
  Tooltip) under a stage pinned in the sub-divisions bar (`Options/Window/WidgetsStage.lua`, new, so a game restart):
  a non-secure sample drawn with the look cards' own picture, icon and lines (`W.LookCard`), the prompt's own
  `RenderPrimary`/`ReasonText` for a made-up person, ‹ › as `<` `>`, Wearing or Trying on, the four moments, Show it on
  my screen and Move it (the layout's own `general.previewStart` and `appearance.move`); `KIND.legend` (the five reason
  colours), `KIND.placemap` (click a place; the prompt on the screen map is placed from its anchor, not dragged), the alert tried on
  the sample (`appearance.tryAlert`, a flash that takes its own OnUpdate away) and the Font list in each font's own face
  (menu initialiser or the own list). Not done: dragging the map's marker and arrow keys on it (the window holds no
  keyboard), "changed" dots on the tabs. Phase 6 (Diagnostics) is built: a hero over four tabs (What Manners sees, Errors,
  The report, Tools; `Options/Window/WidgetsDiag.lua`, new, so a game restart). The hero (`diaghero`, a composite of
  `holdDiag`, `fullReport`, `markKey`, `reportBug`) is Right now with a lamp, the headline and line from `Page.DiagState`
  (it reads `LauncherState` and puts the answer on five steps: Running, Something to cast, Allowed here, Can see
  people, Someone to buff, with one fix) beside Something went wrong? in three steps. The tabs: the client line and a
  table of every buff (`ns.LeadRows`) with a ruler for the passer-by distance (`ns.ProximityRuler`), the errors grouped with
  their counts (the tab says how many), Full check-up or Short summary over the report's box (`Page.fullText`; the
  check-up no longer goes to the Tools box, which keeps the appearance test), and the tools. Not done: the count
  badge on the tab is plain text after the name. Phases 7 (Achievements: rank, figures, a card grid), 8 (the move editor, `Prompt/MoveBar.lua`), 9 (the locales
  hold no string the code has stopped asking for) and 10 (README, CHANGELOG, listings, pictures) are done; Phases 11
  (verify: render checks, the whole suite, the changed mutations) and 12 (release 1.15.19) are left.
  **Start with `D:/Projects/WOW_Addons/Manners-menu-spec/HANDOFF.md`**: the brief
  and the twelve phases (structure, style, Home, tooltips and sub-menus, the Look studio, Diagnostics,
  Achievements, the move editor, locales, docs and screenshots, verify, release). The same folder holds the
  HTML mockup (`mockup/menu-v3.html?class=MAGE`), `menu-ia.json` (every page's sections with the real control
  keys), 46 reference screens and the CurseForge paste guide. `DESIGN.md` is the design law. Delete the folder
  once 1.15.19 ships.
- **On master, unreleased, shipping with the menu:** the author egg (not in the changelog), campsite buffs left
  alone by default, a health line for each action (issue 111), 216 In character lines, four fonts (`Fonts/`),
  a switch per spell for "only when an enemy is near" (`ownBuffs.dampenFoe`, `amplifyFoe`, `barrierFoe`;
  `ns.SplitFoeOnly`), look cards at 512 x 128 and Arcane Mage's lines off its glow, the new listings (the AI
  banner `manners-how.jpg` gone). The CurseForge paste guide for the owner: `Manners-menu-spec/curseforge/`.
- **Watch out:** last night's Nightly and Selftest runs on GitHub (5 December) are red: look before the release.
  Retail live is interface 120107 (12.1.7, since 6 December 2026); PTR2 is 120200: change `tools/maketocs.py` only when live moves.
  tests/scenarios/autoprofile.lua is flaky (issue 110). The old worktree `Manners-wt-menu` (`menu-redesign`) is
  superseded: tag `archive/menu-redesign`, then remove it.
- **Waiting on players:** 103, 105, 100, 94, 82. **Waiting on the owner:** issue 99's game data; three drafted
  CurseForge replies to post.

## State

- **Released:** 1.15.17 (4 December 2026), on all five clients through
  CurseForge, Wago and GitHub. `CHANGELOG.md` says what each version brought.
- **The owner does not test in the game** (21 November). The code is taken as
  working once the suites pass; players' reports find the rest, with
  `/manners debug`, `/manners errors` and the full check-up as their evidence.
  The game-only questions in the history file are notes for when a report
  comes in, not a to-do list.
- **Tests:** the whole scenario suite (`tests/runscenarios.py --jobs 4`, about
  15 minutes) runs before every release. The full selftest runs on GitHub
  (`selftest.yml`). Off Forever, `runscenarios.py --flavour X --baseline` shows
  only the reds not already in `tests/baselines/<X>.txt`. `check.py
  --baselines` runs that for all four other clients (about 95 minutes of two
  cores), so it is a release-time step, not one for every change.
- **Players' reports** are GitHub issues labelled `player`. `/answer-comments`
  and `/handoff` run the pass. The Wago page text is set aside by the owner:
  releases still upload there.

## Open

- **KoriKaiMoon: party members missing a paladin's blessings ignored in a
  dungeon (Forever).** Not reproduced. `tests/scenarios/dungeon-party.lua`
  walks a five-man in an instance out of a fight with the defaults: everybody
  missing a blessing is offered, also with the spell's range check silent and
  the follow prompt withheld, with Greater Blessing of Kings and its symbols
  (too few of one class for it), and again after a pull.
  `tests/scenarios/forclass.lua` already covers another paladin's blessing.
  Left to look at: range or aura reads that the game answers differently inside
  an instance (a "no" from `IsSpellInRange` or the follow prompt, or reads
  withheld after the fight is over), and *Only offer people whose buffs can be
  read*. A `/manners debug` from inside a dungeon while it happens is needed.

- **GitHub issue 28 (first press of a CLICK bind errors).** Nothing in the press
  path fails on a first press: the mock casts once on it. Waiting on the
  player's error text or a `/manners clicks` log. Meanwhile the key boxes take a
  controller button (`WidgetsChoice.lua`, `tests/scenarios/gamepad-key.lua`).
- **Other-client suite baselines remain conservative fixtures.** The exact data
  and client-specific focused files are green, but the whole off-Forever suites
  keep their historical failure baselines. New lines still fail a release;
  build/interface churn in those lines is normalized.
- **Release boundary.** Full Forever scenarios, the final quick gate, the
  package round trip and the game-folder hash install are the last pre-release
  steps. Commit, merge, publish and closing/replying to player issues remain the
  owner's call.

## Decisions

Code comments point here (`STATUS.md`) for these. They are decisions rather
than code; do not undo them.

- **`verbose` stays on by default** (decided 2026-10-17). Every player gets
  "X buffed you" and the line saying why a cast failed: a new player sees the
  addon notice favours. AceDB stores no value equal to its default, so changing
  the default would flip everybody who never touched the setting.
- **The real player names in git history stay** (decided 2026-10-17): nine
  names in two commits from before the v0.9.5 scrub, plus the pre-scrub
  screenshots as blobs. All of it was public long before, a rewrite would
  change every hash and tag and still leave copies in clones and GitHub's
  caches.

- **The bar macro carries the cast** (decided 2026-11-02): the client refuses a
  macro that /clicks a button which runs a macro (Blizzard, WoWUIBugs #552;
  retail 11.0.2, the Classic clients since), so no macro may /click
  MannersPrompt. Do not go back to a /click body. The bar's copy says no line:
  only a press of the prompt judges the line at the last moment (HoldLine).

- **The first-name fallback was removed deliberately.** The macro sends one
  `/target`, carrying the full name. Both `CHANGELOG.md` 1.3.0 and
  `.github/AUDIT.md` argue for offering the bare first name as well; both are
  marked superseded, and there is a note above `ExpirePendingClick` in
  `Clicks.lua` saying why. Do not restore it.
- **The aura scan corroborates rather than recognises.** It does not try to
  tell a refusal from an empty list — it cannot, because the shape a refusal
  arrives in is unknown. Nothing primes, prunes or announces on one reading.
  A refusal that repeats identically across two readings is indistinguishable
  from holding nothing, and that residue is documented in the code.
- **A favour names who was there when the aura landed**, not who holds that
  nameplate token when it is noticed. A sighting nobody could name is never
  announced.
- **The never-offer list does not apply to a favour owed.** Somebody on it
  who buffs you is still offered the return, because returning a favour is
  the point of the addon; the options page says so. Shift-right-clicking an
  owed person lets that one favour go too, or they would come straight back
  when the skip ran out -- including somebody who was already on the list.
  Friends-first orders people *within* a kind of offer (group, passers-by)
  and never across one, and below the range key: a friend known to be out of
  range never leads over somebody in range.
- **The mute list (Who to skip, `filters.skipMuted`, off) follows the never-offer
  list**: a favour owed and its thank are excepted, and, as with the other skip
  switches, your target and focus are still offered (a resurrection included;
  an ask holds a muted player regardless). Read live, never copied or written;
  its own muting switched off skips nobody. Shown only while its saved table is
  there (GitHub issue 30).
- **The combat log is an addition, never a replacement.** It is registered only
  on Classic Era, Burning Crusade and Mists — Forever and retail refuse it — and
  it exists for the one thing the aura scan cannot do anywhere: name a stranger
  with no unit token, from `SPELL_AURA_APPLIED`'s GUID via
  `GetPlayerInfoByGUID`. It goes through the same `NoteFavour`, not a queue of
  its own, and none of the aura scan's corroboration applies to it: a log line
  is an event, not a reading that might be wrong. Where both sources run they
  agree through one claimed-and-consumed mark, so a landing both of them see is
  announced once and a genuine recast still counts.
