# Borrowed Bravery

**[Play it in your browser](https://harry0052.github.io/borrowed-bravery/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original landscape platformer for phones, built with **Godot 4.7** and GDScript.

Sir Crumb is a mouse knight in a gigantic house, on a quest for the Thimble
Crown. Ordinary things become his tools and kingdoms:
- a pencil, pushed, knocks a ruler over a gap to make a bridge;
- a sugar cube becomes a step;
- a drawer pops open into a ledge;
- a teacup on its side is a place to hide.

Cats prowl, and each shows a ring for exactly how far it can see. In the
kitchen, Duchess wakes and gives chase. Cheese flags save your place and give
craft pieces, and the craft shelf turns them into a Button Shield and a Spool
Glider. Tilly, a quick little mouse from behind the skirting, tells the story
between rooms.

There are three rooms: the bedroom, the study and the kitchen. Each has
three lost buttons to find.

Landscape only, and fully offline. There are no accounts, ads, analytics or purchases.

| A mouse knight | A quest begins | A pencil and a ruler | Hide from the cat | A friend in the walls | Sugar-cube stairs | Duchess is awake | Craft tiny tools |
|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_a_mouse_knight.png) | ![](store/screenshots/02_a_quest_begins.png) | ![](store/screenshots/03_a_pencil_and_a_ruler.png) | ![](store/screenshots/04_hide_from_the_cat.png) | ![](store/screenshots/05_a_friend_in_the_walls.png) | ![](store/screenshots/06_sugar_cube_stairs.png) | ![](store/screenshots/07_duchess_is_awake.png) | ![](store/screenshots/08_craft_tiny_tools.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the rules:
    - coyote time and the jump buffer work, and the jump is the same height at 30, 60 and 120 steps a second;
    - the on-screen buttons never overlap, at six screen sizes, with notch insets and larger controls;
    - a respawn puts every pencil, ruler, drawer, sugar cube and cat back;
    - cheese flags hold for the run, even across a restart;
    - each cat sees exactly as far as its ring, always winds up first, and can't see into a hiding place;
    - each room can be finished, and its puzzle is needed;
    - the house's progress and crafting;
    - save repair;
    - random input in every room.
  - A content report that plays each room by its reference route.
  - An automated play-through with real touch input, at four landscape screen sizes, with larger text and on a simulated notched phone. It covers:
    - walking with the arrows, and walking and jumping with two thumbs at once;
    - the push button;
    - a fall and the respawn;
    - the app sent to the background at a cheese flag;
    - the cat's ring checked pixel by pixel against the rules;
    - all three rooms and the craft shelf.

    On every screen it checks that no text is smaller than 13 px and that all text has enough contrast.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - How the controls feel under real thumbs.
  - Play on a physical phone.
  - Whether the rooms are long enough.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **Controls.**
  - Left thumb: the two arrows walk.
  - Right thumb: the big button jumps (hold it for a higher jump); the smaller one pushes.
  - A jump pressed just before landing, or just after running off an edge, still counts.
  - Keyboard: arrows or A/D, Space or W, E or X.
- **Push** a pencil to knock its ruler into a bridge or pop a drawer open. Push a sugar cube one step along.
- **Cats** see as far as the ring around them. When one spots you, the ring turns red and fills: get out of it, or hide in a teacup or behind an inkpot. In the kitchen, Duchess chases you from the back of the room: inside the red band, her paw can reach you. While she is off the screen, a red glow at the left edge warns you.
- **Cheese flags** save your place for the run, even if you close the app. A fall brings you back to the last one, with every pencil and sugar cube back where it began. Lost buttons are yours as soon as you touch them.
- **The craft shelf.** Every cheese flag gives one craft piece, once. Two make the Button Shield, which turns a cat's paw aside once after each cheese flag. Three make the Spool Glider: hold jump while falling to float.
- **Settings** include larger controls, larger text, reduce motion, sound, music and vibration.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/bravery-shots 844x390
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 title, the house, a room, the craft shelf, the recap
scripts/core/           boot, palette, content loading, the save model
scripts/game/           the room simulation, the house's progress, the button layout, the reference player
scripts/ui/             screens, the room view, Sir Crumb, the cats, Tilly's portraits
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   rooms.json (maps, cats, story, reference routes), tuning.json
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (audio, icons, room report, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

`scripts/game/room_sim.gd` simulates a room on a fixed 1/60 s step, with no
nodes. The screens only draw it and feed it input. That is what lets the
tests, the content report and the bots play rooms exactly as a player does.

## Making rooms

- Rooms are text maps in `data/rooms.json`; the legend is at the top of the file.
- Each room also has its cats, its story, and a reference route (`solution`), a short list of steps such as `["go", 12]`, `["hop", 15]` and `["act"]`.
- After changing a room, check it can still be finished and that its puzzle is still needed:

```bash
godot --headless --path . --script res://tools/room_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, story, code, art and audio in this repository are original to
this project. See [LICENSE.md](LICENSE.md) for terms and third-party notices:
the Godot Engine, and the Nunito and Fredoka fonts under the SIL Open Font
License. The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
