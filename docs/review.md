# Review: 2D Platformer starter (phase 2)

## What was missing or weak

- **Art.** Every object was a flat Polygon2D or ColorRect: a grey strip, a red square for the hazard, a green square for the goal, a white box for the runner. The level filled about a quarter of the 1280x720 window because the camera had no zoom.
- **Readability.** Nothing told the player what the red and green squares meant. The rule "the goal does not count while you overlap the hazard" was invisible: stepping on the hazard and being refused looked exactly like doing nothing.
- **Feedback and audio.** No sound, no animation, no particles, no reaction to leaping, landing, the hazard, or the goal. The goal swapped scenes on the same frame it was touched.
- **HUD.** No title, no controls on screen, no pause screen (Escape froze the game with no sign of it).
- **Follow-on scene.** `span.tscn` was a dark rectangle and a grey bar with no text, so it was unclear the level had been cleared.
- **Docs.** The README had no credits, no header image, relative media links (which break in the release zip), and no "Publish on Blazium Games" section.

## What changed

- **Art (CC0, Pixel Adventure 1 by pixelfrog-assets).** Ninja Frog runner with idle, run, rise, fall, and hit strips; grass terrain nine-patches for the ground and ledge; a row of spikes for the hazard; a checkpoint flag pole for the goal that raises its flag when the goal counts; a slowly scrolling purple backdrop; a brown platform and a riding frog in `span.tscn`. The camera zooms 2x so the level fills the window. Pixel art uses nearest filtering project-wide.
- **Feedback.** Notices for every rule: spikes entered (sticky until you leave), spikes left, goal refused, goal counted. Hit pose, red flash, and a small screen shake on the spikes; stretch and squash with a dust puff on take-off and landing; confetti and the flag raise on the goal, with a 1.4 s cheer before the scene change (the runner stands still during it and pausing holds it).
- **Sound (CC0, Ninja Adventure by pixel-boy).** Leap, spike hit, goal refused, goal reached. All between -10 and -14 dB. No music, to keep the starter small.
- **HUD and pause (CC0 font m5x7).** Title tag in the Hub colours (#231C37 base, #AD41DE accent), a controls line, a centred notice line, and a pause veil with "PAUSED", how to resume, and "Made with Blazium". `span.tscn` shows "LEVEL CLEAR" and where to build the next level.
- **Code.** `scripts/flipbook.gd` (strip player) and `scripts/overlay.gd` (notices and pause veil) are new. `presenter.gd` gained `attempt_goal()`, which the goal area and the demo driver both use, so the refusal is visible in the demo. Rules, node paths used by tests and MCP (`Runner`, `HazardStrip`, `GoalStrip`, `SheetLens`, `MovingStep`) are unchanged. `rules.gd` and the tests were not touched.
- **Demo driver.** Captions use the pixel font and the new wording; `DEMO_NO_CAPTIONS=1` records clean frames.
- **Docs and media.** README header, screenshot, and video as absolute URLs, a "Publish on Blazium Games" section, and a Credits section. New header image, screenshot, and preview video.

## Still left

- The level is still one screen with one hazard and one goal. The spikes and the flag are far apart, so in normal play you cannot touch both at once; the refusal is shown by the demo (and by MCP `exercise_plat2d`), not by a layout that invites it. A designer could move the spikes next to the flag.
- The spikes do not hurt or push the runner; they only block the goal, as the rules say. Leaping on the spikes exits and re-enters their area, so the hit sound plays again on landing.
- The ledge is never needed to reach the goal.
- `span.tscn` has no collision or input; it is a showcase for the next level.
- No music loop.
