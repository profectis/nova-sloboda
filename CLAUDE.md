# Sloboda – project guide for Claude Code

Sloboda is a cozy 2D pixel-art settlement builder set in real Ukrainian places from Lviv to Kharkiv
and down to Khortytsia, 1648–1775. Starting from a small place, the player grows a free Cossack
settlement (sloboda), hosts Zaporozhian Cossacks, sends salt caravans south and holds out against
raids and the power of Muscovy. It is a sister project of `bernensis` (same idea,
Canton of Bern) and follows its core ideas, but shares no code with it (see "Tech").

Design concept (German): "Sloboda – Spielkonzept" doc. When this file and the doc disagree, ask.

## Pillars
1. **Cozy, not grim.** Building, seasons, community. Danger exists (winter, steppe fire, bandits),
   but the game is about surviving and growing, not about war.
2. **Small and readable.** Few resources, few buildings, every system visible on screen.
   Prefer one good mechanic over three half-done ones.
3. **Rooted in real history and culture,** told through everyday life (khaty, chumaks, fairs, kobzars).
4. **Bilingual from day one:** English first, Ukrainian second. No hard-coded player-facing text.

## Tech
- Engine: **Godot 4.8, standard build (GDScript), exactly this version.** See "Godot version pinning" below.
- The core (map grid, building placement, economy tick, seasons, save/load) lives in `core/`, written in
  GDScript for this repo. `bernensis` is a JavaScript browser game, so its code cannot be shared; use it as a
  reference for proven ideas (daily ticks, placement rules as data, refusal reasons as IDs).
  Game-specific code must not leak into the core; core must not reference Sloboda content.
- Content is data-driven: buildings, resources, prices, events live in `data/` (JSON or CSV), not in code.
- Pixel art: 16×16 tiles, nearest-neighbour scaling (3× or 4×), no anti-aliasing, no sub-pixel movement.
- Desktop only (Windows, macOS, Linux). Target 60 fps on a mid-range laptop.
- The economy simulation must run headless so it can be tested without graphics.

## Godot version pinning (set this up first)
Claude Code uses whatever Godot binary is on this machine, so the version is enforced by the repo itself.
On the first session, create these files exactly, then commit them:

1. `.godot-version` containing one line: `4.8.stable`
2. `tools/check-godot.sh`:
   ```bash
   #!/usr/bin/env bash
   # Fails if the Godot binary in $GODOT (or `godot` on PATH) is not the pinned version.
   set -euo pipefail
   ROOT="$(cd "$(dirname "$0")/.." && pwd)"
   WANT="$(tr -d '[:space:]' < "$ROOT/.godot-version")"
   BIN="${GODOT:-godot}"
   HAVE="$("$BIN" --version 2>/dev/null | head -n1 || true)"
   if [[ "$HAVE" == "$WANT"* ]]; then
     echo "Godot OK: $HAVE"
   else
     echo "WRONG GODOT VERSION: need $WANT, found '${HAVE:-none}' ($BIN). Do not run or migrate the project until this is fixed." >&2
     exit 1
   fi
   ```
3. `tools/check-godot.ps1` (Windows), same logic:
   ```powershell
   $root = Split-Path -Parent $PSScriptRoot
   $want = (Get-Content "$root/.godot-version" -Raw).Trim()
   $bin  = if ($env:GODOT) { $env:GODOT } else { "godot" }
   $have = (& $bin --version 2>$null | Select-Object -First 1)
   if ($have -and $have.StartsWith($want)) { "Godot OK: $have" }
   else { Write-Error "WRONG GODOT VERSION: need $want, found '$have' ($bin)."; exit 1 }
   ```
4. `.claude/settings.json` with a SessionStart hook, so every Claude Code session starts with the check:
   ```json
   {
     "hooks": {
       "SessionStart": [
         {
           "hooks": [
             { "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/tools/check-godot.sh\"" }
           ]
         }
       ]
     }
   }
   ```
   (On Windows without bash use `powershell -File "$CLAUDE_PROJECT_DIR/tools/check-godot.ps1"`.)

Rules:
- Run the check script before every test or export run. If it fails, stop and tell the user; never work around it.
- Never change `.godot-version`, `config/features` in `project.godot`, or migrate the project to another Godot version
  unless the user explicitly asks for an upgrade.
- Create the project with Godot 4.8 so `project.godot` records `"4.8"` in `config/features`.
- The editor binary path lives in the environment variable `GODOT`.
- Optional later: GitHub Actions that download exactly the version in `.godot-version` and run the headless tests.

## Localization rules
- Every player-facing string is a key, e.g. `BUILDING_KHATA_NAME`, `EVENT_LONG_WINTER_BODY`.
- All strings live in `locale/strings.csv` with columns `keys,?plural,en,uk`. Add the `en` text whenever you add a key;
  leave `uk` empty or mark machine drafts with a leading `[MT]` so a human reviewer can find them.
- Ukrainian has three plural forms (1 / 2–4 / 5+, with 11–14 using the "many" form). Always use the engine's
  plural API (Godot: `tr_n()` and the `?plural` CSV column), never `if count == 1`.
  Further plural forms follow in rows with an empty key; the `?pluralrule` row holds the rules of both languages.
- UI must tolerate ~40 % longer text: no fixed-width labels, let panels grow or wrap.
- Font: Pixel Ultima (OFL, licence in `game/ui/fonts/`), only in multiples of 16. It lacks ʼ and →, which come from
  `extra_glyphs.gd`. Add further missing characters there; a test checks all texts and the Ukrainian alphabet.

## Setting glossary (use these spellings)
| Term | Meaning |
| --- | --- |
| Sloboda | Free settlement, exempt from dues for some years |
| Khata | Whitewashed clay house with thatched roof |
| Chumak | Ox-cart trader who hauls salt and fish from the south, grain to the south |
| Valka | A chumak caravan |
| Sich | Fortified Cossack camp on a Dnipro island |
| Otaman / Hetman | Elected Cossack leader / head of the Cossack state |
| Rada | Assembly where Cossacks decide together |
| Kobzar | Wandering singer, brings news and stories |
| Kalyna | Guelder rose, red berries, national symbol |
| Korchma | Village inn; needed to host visiting Cossacks |
| Zymivnyk | Cossack winter farmstead with livestock |
| Kish otaman | Elected head of the Sich |

Use Ukrainian transliteration: Kyiv, Lviv, Dnipro, Chernihiv, Chyhyryn, Baturyn, Kamianets-Podilskyi, Kharkiv, Zaporizhzhia, Poltava, Dykanka, Khortytsia, Chortomlyk, Vorskla, Oril.
Never Russian forms (Kiev, Dnepr, Chigirin).

## Content guardrails
- **Muscovy is the enemy power.** In all game text the state is called **Muscovy** (en) / **Московія** (uk),
  its people and soldiers **Muscovites** / **московити**, the ruler **the Tsar** / **цар**, also after the 1721 renaming.
  A codex entry explains that Muscovy renamed itself "Russian Empire" in 1721. Never use "Russia"/"Росія" in UI or story text.
  The word **москаль** (historically "Muscovite", later "soldier") is a slur today: only in character dialogue, never in UI.
- Muscovy appears as voivodes, garrisons, tax collectors and punitive expeditions. Every enemy event is based on a real
  event (see "Enemy events" below) and names year and place.
- **Then and now:** the epilogue links the past to the present briefly (text panel after the fall of the Sich,
  donation link in the credits). No present-day war imagery in the game.
- Historical wars appear only as background news or event cards, never as playable large battles.
- The 1648–49 massacres of Jews and Poles must not be glorified; Jewish craftsmen and traders appear as ordinary residents.
- Do not portray Crimean Tatars as an enemy people. Threats are nameless bandit gangs and nature.
  Crimea is a trade partner (salt).
- "Novorossiya" / "Little Russia" only inside letters from Muscovite officials, never as neutral names.
- No anachronisms: no sunflowers (mass farming came in the 19th century), no potatoes in the early game.

## Visual style
Petrykivka folk painting meets pixel art: whitewashed walls, golden thatch, kalyna red accents,
embroidery (vyshyvanka) borders on UI panels. Warm in summer, blue-white with glowing windows in winter.

| Name | Hex | Use |
| --- | --- | --- |
| Lime white | #F2EBDD | Walls, UI background |
| Straw | #D9A845 | Roofs, ripe wheat |
| Steppe grass | #A9A548 | Summer meadow |
| Deep green | #3F6B3A | Trees, ornaments |
| Black earth | #3B2A22 | Soil, outlines, text |
| Dnipro blue | #3E6E8E | Rivers |
| Kalyna red | #B8312F | Accents, embroidery |
| Snow blue | #DDE6EE | Winter |

## Map, start places and campaign
- Two levels: a **region map** (real topography, ~2 km per tile, borders around 1700) and **settlement maps**
  (3/4 view building sites derived from the real terrain of each place).
- The region map covers Ukraine from Lviv to Kharkiv and down to Crimea. Lands around 1700: Hetmanate under the Tsar
  (left bank plus Kyiv), Poland-Lithuania (right bank, Volhynia, Galicia, Podolia), Zaporozhian Liberties (south),
  Muscovy incl. Sloboda Ukraine (north-east; Ukrainian Line from 1731), Crimean Khanate (south), Ottoman Empire with
  Moldavia (south-west), Hungary (beyond the Carpathians).
- Start places (all real), each a chapter with a fixed time window, in campaign order:
  Chyhyryn 1648–1658 (medium), Dykanka 1658–1668 (easy), Lviv 1665–1675 (medium), Kyiv 1686–1696 (medium),
  Baturyn 1698–1708 (hard, ends with the sack of 1708), Kamianets-Podilskyi 1710–1720 (hard, back to Poland in 1699),
  Poltava 1720–1730 (medium), Khortytsia 1765–1775 (hard, the player's Sich, ends with its destruction in 1775).
  Proposed short campaign: Chyhyryn, Dykanka, Baturyn, Khortytsia; the other four are standalone scenarios.
- Dnipro course: use the pre-1932 river with the rapids (today flooded by the reservoir), not the modern reservoirs.
- Map data is generated by scripts in `tools/map/` from a DEM and river data; never hand-edit generated tiles.
- **Short sessions:** every start place is a chapter of about 45–75 minutes (8–12 game years, one season about
  1.5 minutes, one year about 6 minutes). The campaign chains chapters chronologically with time jumps; free play
  has no end. Saving is possible at any time. Keep these timings in `data/balance/time.json`.

## Core systems (target for v1)
- Resources: grain, wood, salt, silver (thalers). Families as population.
- Seasons: spring sow, summer harvest, autumn caravan and stockpile, winter survive.
  Families without a house or firewood leave in winter.
- Sloboda freedom: tax-free years attract settlers; ending them brings silver but fewer newcomers.
- Chumak caravans: send ox carts south with grain, they return with salt and fish; 2–3 trips per season,
  risk scales with size and escort.
- Defence through buildings (palisade, watchtower with signal fire, small militia), no unit micromanagement.
- Endgame: found a Sich on Khortytsia that protects nearby settlements. Chortomlyk Sich exists as a neighbour (NPC) until 1709.
- **Visiting Cossacks:** from year 2, once a korchma exists and the settlement has 10 families, Zaporozhians pass by.
  Hosting costs food and a bed; guests stay one season and give a bonus by type (veteran: defence, kobzar: happiness and
  story, smith: cheaper tools, steppe guide: safer caravans, horse breeder: allows a zymivnyk, scribe: lower dues to the Tsar).
  Each visit raises **standing with the Sich**; high standing brings more guests, guests who settle, and help during raids.
- **Enemy events (Muscovy):** billeting of soldiers, tax collectors, forced labour (Ladoga canal, 1720s), punitive expeditions
  (Baturyn 1708, Chortomlyk 1709), fortress building (Ukrainian Line 1731, Oleksandrivsk 1770), fall of the Sich (1775).
  All values live in `data/events/`.

## Working agreement
- Plan first for anything bigger than one file; keep tasks small (one building, one system, one event).
- After each change: run the headless tests and the game; report what you could not verify.
- Headless tests: `bash tools/test.sh` or `powershell -File tools/test.ps1` (both check the Godot version first).
  Tests are `tests/test_*.gd`, extend `tests/support/test_case.gd` and have `test_` methods. Any script error fails the test.
- All pictures are drawn in code: ground in `game/world/ground.gd`, buildings in `building_art.gd` (map and building bar),
  icons as text in `game/ui/icons.gd`, panels in `embroidered_box.gd`. A new building needs a drawing there, a new resource an icon.
- Everything in `game/world/` that moves is only for show: it reads the settlement, never changes it, and is not saved.
- Balance: `"$GODOT" --headless --path . --script res://tools/simulate.gd` plays the first year with several plans, all ten
  years with several styles and every start place with cards and trade. Run it after changing values in `data/`.
  Parts run at the same time with names behind `--` (`year`, `styles`, a start place); tests likewise with `tests/run.gd -- 1/4`.
- Events are cards in `data/events/*.json` (fields: `CARD_SCHEMA` and `CHOICE_SCHEMA` in `game/game_data.gd`). Each card needs a
  choice that is always possible; historical ones carry `{year}` in the title. Threats grow by `danger_percent_per_year` of the place.
- Sounds and music: `python tools/sound/make_sounds.py` computes them all. Never add recorded files without their licence.
- Maps: `tools/map/make_placeholder_maps.py` and `make_placeholder_region.py` draw sketches by hand-set lines, not yet from a DEM.
- Ukrainian drafts keep their `[MT]` in the CSV; `game/draft_translation.gd` hides it in the game. Remove it after a human review.
- Start the game with `"$GODOT" --path .`. In a fresh clone or after changing `locale/strings.csv`, run the tests first:
  they import the texts, otherwise the game shows keys or old texts.
- Commit messages in English, imperative mood.
- Milestones: M1 prototype winter (Dykanka) → M2 settlement → M2b living village
  (people, day and night, animals) → M2c look (ground, buildings, embroidered UI, title, pixel font)
  → M2d small everyday stories and sound → M3 trade → M4 region map, first three start places, visitors, enemy events → M5 Ukrainian and release.
  Do not start features from a later milestone without asking.
