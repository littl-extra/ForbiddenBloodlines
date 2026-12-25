# New Player Audit: Minute 1 to First Night

Static trace of the shipped flow: title -> New Game -> march -> fight ->
capture -> claim -> End Day -> feed -> fuse. No playtest was run; every
finding is read off code, with file references. Priorities: P0 blocks or
traps a new player, P1 confuses or misleads, P2 polish.

## The path as built

Title (`title.gd`) -> expedition map (`expedition.gd`) -> battle
(`main.gd`) -> back to map -> farm (`homestead.gd`) -> fusion lab
(`fusion_lab.gd`, reachable only from battle). Objective text comes from
`src/game_state.gd:48` `objective()` and renders on the map only.

## P0: traps and dead ends

1. **The fusion lab is unreachable in normal play.** Scene changes:
   map -> battle/farm, farm -> battle/map, lab -> farm, battle ->
   farm/lab/map. There is no Lab button on the map (`expedition.gd:119-128`
   has Fight/End day/Net/Farm) or the farm (`homestead.gd:89-104`).
   The only door to fusion is a button inside a battle (`main.gd:135`).
   A player following the objective ("fuse a chimera") has nowhere to go.
   Fix: Lab button on map and farm; remove Farm/Lab from battle.

2. **Workers can empty the marching squad, with no way back.**
   `homestead.gd:121` `_assign_demo_workers()` assigns up to 5 squad
   creatures to work, which on day 1 is the entire roster plus captures.
   No UI calls `assign_to_squad()` (`src/game_state.gd:74`) anywhere.
   The player then marches and Fights with whoever is left, possibly
   nobody: `can_fight()` (`src/expedition.gd:133`) never checks for a
   marching, conscious squad, and `battle_roster()` can return only
   wild units. Fix: per-creature assign/recall UI, keep at least the
   squad cap marching, block Fight with a plain reason when squad is
   empty or all KO.

3. **Battle victory strands the player.** On winner, `_process`
   (`main.gd:454`) resolves rewards and then just stops. No victory
   panel, no capture/claim summary, no "return to map" prompt; the
   title line quietly appends "Squad wins." The player must guess that
   Map is the exit. Same on a loss, with no guidance at all. Fix:
   end-of-battle panel: result, captured names, meat, node claimed,
   nets left, one Return button. This is also where capture feedback
   belongs; right now a capture is a floater and silence.

4. **Dev buttons are player-facing in battle.** Endgame (`main.gd:141`,
   tier 4 + doubled HP + Auto), Step, Restart (reseeds a demo fight,
   discarding the real pending battle context), Gambits editor, Auto
   toggle, Farm, Lab: twelve buttons surround a first-time player whose
   doctrine is "hands first, automation earned." Auto and Gambits on
   minute 1 directly contradict the How to Play text. Restart during a
   real node fight is an exploit/confusion hybrid. Fix: hide
   Endgame/Step/Restart behind a dev flag; gate Auto/Gambits until
   earned (or at minimum until after first capture); battle exits only
   via Map/forfeit with confirm.

5. **Leaving battle mid-fight corrupts flow.** Farm/Lab buttons
   (`main.gd:133-136`) change scene without resolving or clearing
   `pending_battle`. The next battle entry silently resumes the stale
   pending fight (`main.gd:322`), whatever node the player thinks they
   are fighting. Fix: no scene exits mid-battle except forfeit, which
   resolves as a loss and clears pending state.

6. **Favorite-meal bond is unreachable for half the bloodlines.**
   Farm UI cooks only flour/bread/omelet (`homestead.gd:75-83`).
   Turnip stew, ember-pepper skewer, roast meat have recipes
   (`src/homestead.gd:33-40`) but no buttons; elixir (Mire favorite)
   has no recipe at all; plots only ever sow wheat, so turnip and
   ember-pepper seeds are dead inventory. Kiln/Briar/Mire bond can
   never grow from feeding, so their fusion gate is a wall the
   objective tells the player to climb. Fix: recipe buttons for every
   favorite meal, crop choice on plots, an elixir recipe.

7. **Lab parents are fixed and unchangeable.** `_reset_parents()`
   (`fusion_lab.gd:130`) always takes roster[0] and roster[1]; the
   roster list is a label, not a picker. If those two lack bond, the
   lab is a dead screen even when other pairs are ready. Fix: tap two
   roster entries to choose parents; show bond pips and the gate.

## P1: objective guide lies and stalls

8. **Objective ignores feasibility.** `objective()` checks roster size,
   claims, strongholds, day. It never checks move left, nets, KO,
   workers, den respawn, or bond. Day 1 after marching to Thorn Den
   and back, move may be gone but it still says march and fight.
   Nets at zero: still "Net it," no craft hint (crafting needs node
   wood/fiber the player may not have). First fight kills everything
   with no capture: den respawns in 2 days, objective repeats
   "capture" with no pointer to Bog/Dusk dens or End Day.
   Fix: feasibility branches: no move -> End Day; no nets -> craft or
   claim sawmill/farmstead; den empty -> nearest live den.

9. **Objective regresses after fusion.** Roster size is the capture
   gate; fusing 4 -> 3 drops the player back to "capture a wild
   creature" even with nodes claimed, because the roster check runs
   before the claimed check (`src/game_state.gd:58-63`). Fix: gate on
   progress flags (ever captured, ever claimed), not live roster size.

10. **No End Day / feed / workers objective ever appears.** The guide
    jumps capture -> claim -> claim -> bond/fuse/stronghold. First
    night (End Day, eating, hungry, bond) is never taught in context,
    and the bond step arrives bundled with fusion and strongholds in
    one sentence. Fix: insert first-night objective after first claim
    or when move hits zero; split bond, fuse, stronghold into steps.

11. **Objective has no spatial anchor.** Text at top of map, no marker,
    arrow, distance, or highlight on Thorn Den; node labels are all
    equal weight. A new player must find "Thorn Den" by reading every
    label. Fix: gold ring/pulse on the objective node, distance in
    move cost in the text.

12. **Map status line misreports the roster.** "Roster N creatures
    marching and working" (`expedition.gd:512`) is just total size,
    including KO and idle. No roster screen exists anywhere: no HP,
    bond, assignment, or species view outside battle nameplates and
    the lab's text list. Fix: roster panel from the map.

13. **Ambiguous map buttons.** "Net" crafts a net (`expedition.gd:124`)
    but in battle Net throws one; same word, two verbs, no cost shown
    until failure. "Fight" is always enabled and fails into the status
    line ("home ground.", "no node here.") instead of disabling with a
    reason. Resource bar shows Cores/Catalysts a day-1 player cannot
    interpret and likely truncates. Fix: "Craft Net (1 wood, 1 fiber)",
    disable Fight off-node with tooltip text, hide late resources
    until first owned.

14. **March tap dead zone.** Release taps in the bottom 460px are
    ignored (`expedition.gd:240`), which covers status/resource/button
    bands but also lower-map hexes on shorter screens; taps there do
    nothing with no feedback. March popup also lacks node contents
    (what lives there, claimed yield, respawn timer). Fix: shrink dead
    zone to actual controls; popup shows den species / node yield /
    claimed state.

## P1: first battle readability

15. **Orders fail silently.** `_order()` (`main.gd:534`) returns with
    no feedback when it is not a player turn. Head/Tail/Net stay
    enabled during wild turns, with no target selected, and Net with
    no stunned Keep target resolves as a wasted wait. A new player
    taps, nothing visibly happens, trust dies. Fix: disable orders
    off-turn; Net disabled until a stunned wild is selected, with the
    reason in the hint line; invalid order shakes/flashes the hint.

16. **Tail and Keep are unexplained verbs.** Hint text teaches Head,
    poise, Net. Tail does a different thing per creature (heal, mark,
    upheave, veil) with no label of what this creature's tail does.
    Keep toggles the selected wild, or silently the first wild if none
    selected (`main.gd:348`), and its purpose (squad stops hurting it)
    is never stated in battle. Fix: order buttons carry the part name
    ("Tail: Pollen Puff"), Keep requires a selected wild and explains
    itself on first use.

17. **Jargon wall.** CT timeline strip, CT numbers, Height, dominant/
    second, signature names, status flags (ROOT, BURN) all render from
    minute 1 with no legend. Nameplates read "Kiln starter 67/67" plus
    poise blocks; species names exist for wilds but starters are
    labeled by bloodline. Fix: first-battle card explains CT as turn
    order in one line; name starters as species; poise blocks get a
    "poise" label until first stun.

18. **Screen crowding.** Title, timeline, think label, unit card, log
    (7 lines), and 12 buttons share a portrait screen; log and card
    sit over the field's lower half where the player's own creatures
    stand. Fixed pixel positions throughout `main.gd` and `title.gd`
    assume 720x1280; landscape or other aspect breaks layout (map UI
    was made responsive, battle/title were not). Fix: anchor battle
    and title UI like expedition; collapse log to last 3 lines with a
    panel behind it.

## P1: farm and lab confusion

19. **Farm teaches by failure.** Plot tap does the next chore but the
    player is never told the sequence per plot state; message is
    "Plot N: till." or "needs time or seed." No crop choice, no water
    indicator beyond soil shade, no growth timer, hens/eggs unexplained,
    "+1 hour" advances 30 game-seconds with no clock explanation
    (title shows day percent). Design says homestead clock runs live;
    scene only advances on buttons. Fix: plot tooltip/state label,
    next-chore hint, day clock bar, live tick or honest turn-based
    framing.

20. **End Day feedback is counts, not consequences.** Map: yields as a
    raw dictionary string. Farm: "Fed N, hungry N." Nobody is named;
    bond gains, hungry identities, raid losses, respawns, and KO
    recovery are invisible. First night should be a report card.
    Fix: night report panel naming who ate a favorite (+bond), who
    went hungry, yields, raids, dens respawned.

21. **Lab speaks in ids.** Status shows raw meal id, `dominant_id`
    (an internal id like p_kiln), trait id, stat deltas as "hp 80^13".
    Meal button does not show which meal is selected. Fuse has no
    confirmation despite permanently consuming parents. Feed can be
    spammed past bond 3 and silently does nothing when favorites are
    missing (fed 0, no reason). Fix: display names everywhere, meal
    name on button, fuse confirm naming both parents, feed explains
    missing favorite and caps at full bond.

22. **No route home from lab.** Lab exits only to Farm
    (`fusion_lab.gd:83`); no Map button. Combined with finding 1, the
    lab is a cul-de-sac off a battle. Fix: consistent nav row
    (Map/Farm/Lab) on map, farm, lab; none inside battle.

## P2: title and polish

23. **Title confirm has no cancel.** New Game over a save shows
    "Yes, new empire" with no way back except force-close
    (`title.gd:157-166`). How to Play and confirm panels can stack.
    Continue shows no day/roster summary. Save existence is checked by
    file presence, so a corrupt save still offers Continue into a
    fresh state. Fix: Cancel button, panel exclusivity, Continue
    subtitle with day and roster count, validate save before offering.

24. **How to Play overpromises order.** It teaches claim -> End Day ->
    fuse as a clean ladder, but the game lets the player hit Workers,
    Auto, Gambits, and Endgame before any of it. Text also says "tap a
    den, tap Fight" while the real flow is tap hex, confirm March,
    then Fight. Fix: match text to real taps; mention march confirm
    and move budget.

25. **Starter identity.** Player creatures are "Kiln starter" etc.
    while wilds get species names; title arc shows six bloodlines the
    player does not own with no labels. Fix: species names for
    starters, bloodline labels on title arc.

## Suggested fix order

1. Nav: Lab on map/farm, strip battle exits and dev buttons (1, 4, 5, 22).
2. Battle end panel + order disabling/feedback (3, 15, 16).
3. Workers assign/recall + squad-empty Fight gate (2).
4. Objective feasibility + progress flags + node marker (8, 9, 10, 11).
5. Favorite-meal production chain + lab picker/names/confirm (6, 7, 21).
6. Night report, roster panel, map button clarity (12, 13, 20).
7. Responsive battle/title layout, title cancel/Continue summary (18, 23).
