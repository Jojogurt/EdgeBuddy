# Changelog

All notable changes to this project are documented here. The project follows
[Semantic Versioning](https://semver.org); until 1.0 the public API may still
change in minor releases.

## 0.9.0 - 2026-12-24

- Changed: building the package now needs Xcode 26 or later (was 16). Apps can still run on
  iOS 18 and macOS 15.
- Changed: the figure moves more like a real body; how it looks has not changed.
  - It moves on through its poses instead of stopping in each one, and still stops crisply where a
    pose is meant to be held.
  - Jumps (`.jumpingJacks`, `.celebrate`) push off, fly in an arc and land in the knees.
  - `.march` is seen from the side: the knee comes up level with the hip, the opposite arm swings
    forward, the standing foot stays planted.
  - `.handstand` kicks up the way people do, seen from the side: arms up, a long step, hands down on
    straight arms, one leg swings up and the other follows; it comes down the same way.
  - `.swing` hangs sideways and swings like on a bar: legs drawn back, swept through, thrown up ahead.
  - `.run` has a new stride: it pushes off with a stretched leg, the other knee drives up; it picks
    up speed over the first step and brakes after the last.
  - `.wave` waves from the elbow, the upper arm still; `.sideStretch` reaches over the head.
  - Seen from the front, bent knees point at the viewer (the leg gets shorter) instead of sticking
    out sideways (`.jumpingJacks`, `.celebrate`, `.flex`).
  - Standing feet stay planted on the edge and the weight shifts over them; the `.flex` stances
    change by stepping instead of sliding.
  - `.nap` and `.wormWalk` get down on one knee at a time; `.champagne` kicks back as it goes off.
  - The climb out steps onto the edge with one foot and stands up on it, without floating above it.
  - Some actions last a little longer (`.handstand` 5 s, `.jumpingJacks`, `.celebrate`, `.swing`,
    `.run`, `.nap`).
- Fixed: turning `loops` on, or Low Power Mode off with `figureMotionEnabled(true)`, while the
  figure stood still did not start the loop again.
- Fixed: the figure could stay hidden after `isWaiting` ended if a scroll had parked it, or when a
  card started to fit without a scroll (content loading, a row expanding).
- Fixed: when its card left the screen during a scroll it could come out again mid-scroll.
- Fixed: pinned or under Reduce Motion, where a tap does nothing, the figure still swallowed taps
  meant for the content under it.
- Fixed: an infinite `appearDelay`, a NaN `tempo` or a NaN pin `spot` no longer crash or restart it.

## 0.8.2 - 2026-11-21

- Fixed: 0.8.0 and 0.8.1 did not compile with Xcode 16 (Swift 6.1): a local constant in the
  stage shadowed a variable that a closure above it already captured.

## 0.8.1 - 2026-11-21

- Fixed: the run along an edge now plants its feet. It uses a running stride of its own, with a
  flight phase between the steps, and moves exactly as far as its steps carry it, at a steady
  pace, instead of gliding to a random spot with the feet sliding on the edge. It is offered
  wherever one cycle fits and runs as many cycles as the room allows. The loader keeps its own
  run in place.

## 0.8.0 - 2026-11-21

- Added: two top-edge actions in the random repertoire. `.nap`: a big yawn, the figure kneels
  and lies down on its side along the edge, the head on one hand, and sleeps, breathing slowly
  while Z glyphs rise beside the head; it startles awake, kneels, stands up and shakes the head.
  It is long (about 12 s), so it comes up about a third as often as the other actions. `.slip`:
  a step, the foot shoots forward as on a banana peel, the figure tips back and drops behind
  the card, catches the edge with both hands, pulls up for a look around, climbs back up and
  wipes its brow. The body stays behind the card the whole time it hangs: only the hands and
  then the head show over the edge. Pin them with `FigurePose.nap` (asleep, a Z beside the
  head) and `FigurePose.slip` (pulled up, looking over the edge); list them on an anchor with
  `.nap` and `.slip`.
- Fixed: the animation clock no longer stops while the champagne's drops are still in the air
  (it paused for a moment right after each burst).

## 0.7.0 - 2026-11-20

- Added: two more opt-in celebrations on the top edge. `.champagne`: a bottle pops into the
  figure's hand and is shaken hard until it goes off to the right (the cork flies, a burst of
  foam and drops, the spray dying down), then shaken again and off to the left; a swig, and the
  bottle is gone. `.flex`: a bodybuilder's routine, each pose hit and squeezed: front double
  biceps, most muscular, side chest, one biceps with the other arm down, abs and thigh. List
  them on an anchor like `.celebrate` (`figureAnchor("podium", actions: [.champagne, .flex])`);
  pin them with `FigurePose.champagne` (going off to the right) and `FigurePose.flex` (the
  double biceps).

## 0.6.1 - 2026-11-20

- Fixed: a pin (`figurePinned(_:)`) whose anchor was laid out off screen and then scrolled into
  view without a scroll gesture (`ScrollViewProxy.scrollTo`) never showed: the stage retried a
  pin only when the anchors or the viewports changed, not when the anchor's frame moved. It now
  takes the pin up as soon as its card fits, as documented.

## 0.6.0 - 2026-11-20

- Added: per-anchor actions. `figureAnchor(_:edges:actions:)` takes the actions the figure may
  play on that anchor, as `FigureActionName`s (`.wave`, `.march`, `.celebrate`, `.flag`, ...;
  a custom character's action by name, `"cheer"`). nil (the default) keeps the edge's random
  repertoire. A list narrows every choice on that anchor: the random pick of each cycle, the
  actions of a run (`FigureStyle.actionsPerCycle`) and the pick after a tap. Each listed action
  plays at the edges where it belongs and only with room for it on screen; an edge with none
  of them is not used for an action. An anchor with nothing playable at any of its edges is
  used only when no other anchor has an action, and the figure then rests there. With a single
  action allowed it plays that action every time. The rest stays allowed everywhere: Reduce
  Motion, Low Power Mode and `isWaiting` rest on any anchor as before. Pins ignore the list.
  `PodiumStep().figureAnchor("podium", actions: [.celebrate])` celebrates on the podium and
  nowhere else.
- Added: `peekingFigure(isEnabled:style:isWaiting:loops:actions:)` takes the same list for its
  single card.
- Added: opt-in actions. `FigureCharacterAction(..., optIn: true)` (`isOptIn`) marks an action
  of a custom character that plays only on anchors that list it, never at random elsewhere.
- Changed: the celebration (`celebrate`) is opt-in. It is no longer part of the top's random
  repertoire: it plays only on anchors that list it (`actions: [.celebrate]`). Pins of
  `FigurePose.celebrate` work as before. `HumanFigure.actions(at:)` still lists it, with
  `isOptIn` set.
- Changed: when the stage picks where to come out for an action it prefers a card edge that
  has an action to play there over one that has none. With the default repertoire every edge
  the figure fits at has one, so nothing changes there.

## 0.5.0 - 2026-11-20

- Added: a celebration on the top edge (`celebrate`), like a winner on the podium. The figure
  crouches, springs up with both arms in a V, hops on the spot two to four times, then stands
  tall with the arms up, nods side to side and brings them down. It is part of the top's
  random repertoire and can be pinned as `FigurePose.celebrate` (held standing in the V).
- Changed: a tap on the figure always answers. While the stage waits (`isWaiting`) a tap no
  longer does nothing: the figure goes back behind the card and comes out again on a top (the
  same card's when it fits), resting, and carries on once the wait ends. A pinned figure and
  Reduce Motion still ignore taps.
- Fixed: when a wait ends while the figure is still coming out (or still moving after a tap),
  it carries on once that move ends instead of jumping to the next action mid-move.
- Changed: the human figure no longer has a rest pose at a side. The pose leaning out from
  behind the card's edge is gone from everything it can show. At a side it only does the flag
  and the climb, always coming out hands first straight into the action and going back the
  same way; it never stands or rests at a side.
- Changed: in a run (`FigureStyle.actionsPerCycle`) a flag or a climb no longer ends standing
  at the side. The figure goes back behind the card the action's own way and comes out right
  away elsewhere (another edge or another card, picked like after a tap) with the next action
  of the run, with no hidden pause; the run keeps its count. A scroll that cuts the run sends
  it straight back from the flag or the climb. A climb to the top of a side by the screen's
  edge no longer ends the run. Runs on the top and the bottom are unchanged.
- Changed: whatever plays without an action never lands on a side: coming out while
  `isWaiting`, Low Power Mode's rest, Reduce Motion's rest and an edge with nothing to play
  use a card's top (the same card's when it fits, else another one; it waits hidden when no
  top fits). A celebration or idle motion turned off right after a flag or a climb of a run
  sends the figure back behind the card, and it comes out again afterwards.
- Changed: `FigurePose.rest` is played at the top and the bottom only (`edges` was `.all`). A
  pin at a side with any pose other than `.flag`, `.rest` included, now plays that pose on the
  top of the same anchor; if the top doesn't fit, the stage plays as without a pin, as for any
  pin that doesn't fit. Pins at the top and the bottom are unchanged.
- `HumanFigure.restPose(at:)` at a side now returns the hidden pose, and `entrance(at:)` at a
  side is empty: the side's actions come out their own way.
- Custom characters (`FigureCharacter`) keep their rest pose at every edge, the sides
  included, and behave as before.
- Demo: the Pinning tab offers only the poses played at the chosen edge (at a side only the
  flag); Playground's text describes the sides.

## 0.4.1 - 2026-11-19

- Performance: the far arm and leg are drawn through an offscreen layer only while they fade
  (in profile); facing front they go straight onto the canvas, with the same result. The
  default human figure is built once instead of on every stage update (every scroll frame).

## 0.4.0 — 2026-11-09

- New: `FigureStyle.actionsPerCycle` — how many actions the figure plays each time it comes
  out, drawn from the range (`1...1` by default, as before). Between them it stands a moment
  on the same edge (a climb or a worm walk may carry it along); the same action may come again,
  only an action with room from where it stands is drawn (no second climb after reaching the
  top). A scroll ends the run once the action playing finishes, then it goes back behind the
  card; a tap starts a new run elsewhere. Only while it loops. Demo: Playground's "Actions per
  appearance".
- Removed: the peek action and `FigurePose.peek` (hanging further out and looking around at a
  side; never drawn at random, only pinned). Sides play the flag and the climb; the side's rest
  pose stays.
- Fix: in a run (`FigureStyle.actionsPerCycle`) a climb to the top of a side where nothing else
  fits from there (by the screen's edge it only climbs) ends the run — it leaves its own way
  instead of standing to lean out and go back.

## 0.3.3 — 2026-11-09

- Fix: a figure on the side of a card in a horizontal pager with `.contentMargins` was cut at
  the card's edge although the margin beside it was empty. A pager's bounds leave out its content
  margins, so since 0.3.1 they ended at the card. The visible area may now reach past the pager's
  bounds by the figure's side box (never past the vertical scroll view), so the figure uses the
  margin. Only the card of the page shown gets it: a card of the next page peeking into the
  margin never gets the figure on its side. The measured area no longer changes on every
  scroll frame of a card in a pager.
- Fix: after a cycle's pause behind the card the figure could come out mid-scroll, from
  frames of a few seconds ago, or stay hidden until the next scroll. The timing tasks kept
  the view's inputs from when they started; they now only signal, and the stage decides with
  the current ones.
- Fix: a viewport change once a scroll stopped (pull to refresh, a bar resizing) could clamp
  a climb into one spot — the figure jumped to the top of the card and climbed in place. Such
  a change now leaves the climb on its path.

## 0.3.2 — 2026-11-08

- Fix: a figure on a card's side could jump when the screen scrolled. The large title
  collapsing (or snapping back) changes the visible area mid-scroll; 0.3.1 then clamped the
  figure to the part of the card still visible once the scroll stopped, moving a running climb
  off its path. Viewport changes caused by a scroll no longer move the figure — it stays on its
  card as the card goes under the bar, like with any scroll; only layout changes clamp it.
- The visible area is rounded to 1/100 pt: its measure jittered by ~1e-14 on every scroll
  frame, which counted as a change each frame.
- Demo: a Pager tab — cards in a horizontal pager inside a vertical `ScrollView` under a large
  title, with "Sides only" (`-EdgeBuddyPagerSides YES`) so the figure climbs often.

## 0.3.1 — 2026-11-07

- Fix (regression in 0.3.0): an anchor inside a horizontal pager (`ScrollView(.horizontal)`
  with `.scrollTargetBehavior(.paging)`) nested in the screen's vertical `ScrollView` took the
  pager as its visible area. The figure was cut off just above the card and beside it, and while
  it climbed a side and the screen scrolled up, it slid along the navigation bar's bottom edge
  instead of staying on the card going under the bar. An anchor's visible area now takes Y from
  the closest vertical scroll view and X from the closest horizontal one (the pager still cuts off
  the cards of other pages), so it no longer changes while the screen scrolls.
- A side spot is clamped to a changed viewport once the scroll stops, not on every scroll frame.
- Demo: the Playground tab has cards in a horizontal pager inside its vertical `ScrollView`.

## 0.3.0 — 2026-11-07

- Fix: right after launch the figure could come out once and stand still forever — when looping became
  allowed (the scene turning active) while the first play was still running, nothing resumed the loop.
- Performance baseline: Swift Testing timings of the pure hot paths
  (`FigureTimeline.joints(at:)`, `FigureSkeleton.init`, IK `placing`,
  `FigureAnchorPicker` at 10 / 100 / 1000 anchors) and `os_signpost`
  intervals (Points of Interest: `joints`, `pick`) for Instruments.
- Less work per scroll frame while the figure is hidden or parked: no pose or
  drawing, and anchor changes are detected with a hash instead of an id array.
- Low Power Mode has a single source (the stage's state); Reduce Motion
  turning on mid-action settles the figure into the rest pose at once.
- `figureHeight(_:)` clamps when set (non-finite falls back to the default);
  a side spot is clamped again when the viewport changes.
- Right-to-left: `FigureEdges.leading` / `.trailing` (also in `FigurePin`) now follow the
  layout direction — leading is the right side in RTL layouts, as documented.
- Stage on any view: each marked view reports the visible area of its own
  scroll view (between the navigation and tab bars), so cards under translucent
  bars no longer count as on screen, the figure is clipped there, and several
  scroll views under one stage (columns, header + list) work independently.
  Scroll phases of all of them are counted, not a single flag. The stage must
  sit inside a `NavigationStack` page / tab, not above it (SwiftUI does not
  pass preferences out of those containers).
- CI: tests also run on the iOS Simulator; Xcode pinned to 16.4; the demo app is built for iOS Simulator and macOS.
- Demo: `Examples/EdgeBuddyDemo` is a committed multiplatform `.xcodeproj` with four tabs
  (Playground, Pinning, Static, Single card); a GIF in the README.
- **Characters.** `figureCharacter(_:)` sets who plays. `FigureCharacter` describes a whole
  character: its own `Pose` (`FigureCharacterPose`: `interpolated(to:_:)`), per edge
  (`FigureEdge`, now public) the drawn box and the card's edge line (`FigureCharacterBox`,
  `referenceHeight` = what `figureHeight` sets), its actions (`FigureCharacterAction`: name,
  one beat of `FigureMotion`, repeats, travel along the edge, pin hold, `playsAtScreenEdge`;
  no actions = edge unused), rest and hidden poses, an optional entrance (default: rise from
  hidden to rest, exit = backwards) and `draw(_:in:color:)`. The stage sequences plays, picks
  cards/edges/spots, lays out, hit-tests and clips from the character's boxes, and keeps Reduce
  Motion, Low Power Mode, pins and RTL as before. See the `Ghost` in the demo.
- **`HumanFigure`** is the built-in stick figure behind that protocol (unchanged motion, layout
  and taps) and carries the look as parameters: `head` (`FigureHead`: circle, SF Symbol,
  text/emoji, image), `headScale` / `limbScale` / `torsoScale` (0.6…1.5), `headColor` /
  `torsoColor` / `armColor` / `legColor`, `mirrorsHead`. `HumanFigure.Pose.points` gives the
  joints as `FigureSkeletonPoints`. `RunningFigure(phase:color:viewBox:figure:)` takes a
  `HumanFigure` for its look.
- Pins name actions: `FigurePin(anchor:edge:action:spot:animated:)`,
  `FigurePin.singleCard(edge:action:spot:animated:)`, `FigurePin.action`; `FigurePose` stays
  as the `HumanFigure`'s poses (now `String`-raw-valued) and `FigurePin.pose` is optional.
- **Replaces the earlier unreleased look API** (never in a release): `FigureAppearance`,
  `figureAppearance(_:)`, `FigureAppearance.character`, the draw-only `FigureCharacter` and
  `Stickman` are gone — use `.figureCharacter(HumanFigure(head:…))` for the look and a
  `FigureCharacter` of your own for a different figure; `RunningFigure(appearance:)` is now
  `RunningFigure(figure:)`. Custom heads are drawn straight into the `GraphicsContext`
  (resolved symbol/text/image) instead of Canvas symbols.

## 0.2.0 — 2026-11-07

- **Pinned figure** for screenshots, previews and snapshot tests:
  `figurePinned(_:)` with `FigurePin(anchor:edge:pose:spot:animated:)` and the
  public `FigurePose`. No entrance delay, no random picks, no loop, no tap
  relocation; it plays the pose and freezes at its hold frame, also under
  Reduce Motion and Low Power Mode. Falls back to the free stage while the
  anchor is off screen or the figure doesn't fit at that edge.
- Top edge: the walk is replaced by a caterpillar **worm walk** (in profile,
  lying on the edge; travels exactly as far as its hands and feet carry it)
  and a new **handstand** (half a cartwheel onto the hands, a balance wobble).
- Side edges: the figure plays **beside the card**, outside its edge — the
  card hides whatever is behind it, nothing plays over the card. It slides out
  from behind the edge; the peek hangs out holding the edge; the **flag** is a
  human flag (hands wide apart on the edge, upper arm straight, never
  crossed); the **climb** faces the card, goes hand over hand and always up to the top of the visible side,
  and is only played where enough of the side is on screen (~136 pt at the
  default height). A side needs that edge on screen; the figure past it may be
  cut by the screen's edge.
- The side climb comes out and goes back on its own: from behind the card a
  hand grips the edge, then the other higher, the body swings out already in
  profile facing the card and the feet find the edge; it leaves the same way
  backwards (body in first, hands let go last), also when tapped mid-climb.
  Turns between the peek and the climb no longer squash the figure flat.
- The side flag does the same: from behind the card the upper hand grips the
  edge, then the lower, and the body swings out straight into the flag; it
  leaves backwards (body in, lower hand, then upper), also when tapped
  mid-flag.
- A side less than 28 pt (scaled with the figure's height) from the screen's
  edge only climbs, and is used only where the climb fits; sides facing other
  content keep the full repertoire. Single cards are never at the edge.
- Never the same action twice in a row (also after rest-only plays, taps and
  relocations), preferring a card or edge that offers something new, and
  never the same edge of the same card twice when there is another.
- Hands and feet on an edge are held by two-bone IK while sampling, so grips
  no longer slip or cross (hang, swing, pull-up, the bottom entrance, flag,
  climb, handstand); bent arms under the bottom edge bend outward.
- `FigureStyle.appearDelay` (default 0.8…2 s): a short wait before the first
  entrance after a screen appears.
- `figureOpacity(_:)`.
- Edge weights: 25 % each (were 60 / 20 / 10 / 10 %).

## 0.1.0 — 2026-11-06

First release, extracted from the Nextleg app.

- `figureStage(isEnabled:style:isWaiting:loops:)` — one figure per screen,
  coming out from behind marked views of a `ScrollView`.
- `figureAnchor(_:edges:)` — marks a view; `FigureEdges` picks the edges
  (top, bottom, leading, trailing) with weights 60 / 20 / 10 / 10 %.
- `peekingFigure(isEnabled:style:isWaiting:loops:)` — a figure on a single card.
- `FigureStyle` / `FigureEntrance` — climb or spring entrance, tempo.
- Customization: `figureColor(_:)`, `figureHeight(_:)`, `figureHaptics(_:)`,
  `figureMotionEnabled(_:)` (overrides the built-in idle-motion policy).
- `RunningFigure` — the figure running in place, for loading indicators.
- Accessibility: hidden from VoiceOver and at accessibility text sizes;
  Reduce Motion, Low Power Mode and inactive scenes stop the loop.
