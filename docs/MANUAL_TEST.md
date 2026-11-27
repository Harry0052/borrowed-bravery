# Manual test plan (physical devices)

Automated tests cover the rules, the save file and a scripted play-through.
They cannot judge feel, sound or real thumbs. Run this list on real hardware
before publishing. Mark each line PASS / FAIL and note the device.

## First launch

- [ ] A fresh install starts with no network connection and reaches the title, in landscape.
- [ ] Turn the phone both ways round: nothing important sits under the notch or the rounded corners.
- [ ] Hand the phone to five people who have never seen the game. Note whether they walk, jump onto the books and push the pencil without help.

## Controls (the blueprint's top risk)

- [ ] Walking with the arrows feels precise, and it's easy to stop on a ledge.
- [ ] Jumping while walking (two thumbs) is comfortable.
- [ ] Late jumps off a ledge and early presses before landing feel forgiving, not floaty.
- [ ] The push button is easy to find without looking.
- [ ] With Larger controls on, nothing feels cramped on a small phone.
- [ ] A thumb resting on an arrow never triggers jump or push.

## Cats

- [ ] The ring is easy to read; the red wind-up gives enough time to react.
- [ ] Hiding in the teacup and behind the inkpot is understood.
- [ ] Duchess's chase is exciting, not unfair; the red edge glow is noticed.

## Interruptions

- [ ] Phone call or notification shade mid-room: paused on return; nothing lost.
- [ ] Swipe the app away after a cheese flag and reopen: the room carries on from the flag.
- [ ] Android back button: in a room it pauses; on the menus it goes back.

## Sound and settings

- [ ] Music and sound volumes work separately; mute is silent.
- [ ] Reduce motion stops the bobbing and the camera's easing.
- [ ] Vibration can be turned off.

## Performance

- [ ] 60 fps in the kitchen chase on a low-end Android phone.
- [ ] Battery and heat are reasonable over 15 minutes of play.

## Store build

- [ ] A release-signed build installs and runs (see `docs/EXPORT.md`).
- [ ] The release manifest has no unexpected permissions.
