# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never played with real thumbs. | Platformer controls are the blueprint's top risk ("slippery platform controls", "small on-screen action buttons"). The buttons are 64 to 115 px, never overlap, and forgive near misses, but only scripted touches have pressed them. | Run `docs/MANUAL_TEST.md` on real phones, including a small one. |
| 2 | The rooms are short. | A perfect run takes 15 to 28 seconds per room; the blueprint aims at about two minutes. First plays with falls, searching for buttons and waiting for cats will be longer, but this is not measured. | Time five new players. Lengthen rooms in `data/rooms.json` if needed; `tools/room_report.gd` checks every change. |
| 3 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 4 | Bundle identifier is a placeholder (`com.harry0052.borrowedbravery`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 5 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 6 | "2.5D depth" is done with a slower-moving back wall and Duchess, huge, at the back of the kitchen. | There are no 3D assets. This avoids the blueprint's "3D asset burden" risk. |
| 7 | "Optional auto-climb on ledges" is not included. | Coyote time and the jump buffer forgive timing instead. Steps are never more than about three tiles high. |
| 8 | The "boss-like cat encounter" is a chase, not a fight. | Duchess cannot be beaten, only outrun. Her reach is a red band on screen, or a red edge glow while she is behind you. |
| 9 | Sir Crumb is small on a phone screen (about 40 px tall). | The camera zooms in so about eight rows of the room fill the space above the thumb buttons. |
| 10 | The giant cat's paw, the pencil and other drawn objects are not checked by the text audit. | Only labels and buttons are audited for size and contrast. |
| 11 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 12 | English only. | All text is in data. |
| 13 | The debug APK manifest lists `android.permission.DUMP` (from Godot's debug template). | Confirm it is absent from the release build's manifest. |
| 14 | Safe-area insets were only exercised with simulated values (landscape notch on the left and right). | Check on a notched device in both landscape directions. |
