# Fusion look genome

Micheal, 2026-12-24: fusions change the look as well as stats
and abilities. Tons of unique combinations. Work through it
as we may. Reference: Jade Cocoon.

## What Jade Cocoon actually does (researched 2026-12-24)

- Appearance is 48 merge slots plus posture plus skin. A pure
  minion has all 48 slots set to its own ID.
- Merging: 32 slots come from the base parent, 16 from the
  secondary, in a fixed interleaving. The result reads mostly
  as the base, visibly grafted with the secondary.
- Posture comes from the base. Skin comes from the secondary.
  Skin tint comes from the resulting element ratio.
- Order matters: A+B and B+A are different creatures in look,
  stats and abilities.
- Stats: base keeps its stats, modified by the secondary's
  growth rates. Abilities: secondary's special attacks
  overwrite same-type attacks, spells stack, physical attacks
  need the body trait in the ancestry (horn attack needs a
  horn somewhere in the family tree).
- Element ratio dilutes across generations: 50/50, then 75/25,
  and an element not refreshed within two generations is lost.
- Lineage tree is shown; every merge is personal history.
- Scale of combinations: 171 minions, 50,000+ basic merges,
  before re-merging merged creatures.
- Jade Cocoon 2 dropped most appearance grafting for seed
  beasts and evolution stages. The first game is the reference.

## Our translation

Our fusion already has the skeleton: meal picks dominant
(base), four parts chosen with at least two from dominant,
exact preview, lineage codex, signature from the pair. The
look genome hangs on that skeleton:

- Posture: dominant parent's species body plan, blended
  toward the other parent by tier difference.
- Torso blend (landed 2026-12-25): torso proportions lerp
  from the dominant bloodline's build toward the second's
  at the genome pattern_ratio (0.34), so the second reads
  in the body itself. The crest stays the dominant's alone.
  Pure creatures keep the dominant build exactly.
- Skin: hide part's bloodline pattern, tinted by bloodline
  ratio (dominant 2/3, second 1/3, forbidden pairs gold-veined).
  Exact tint rule: body color lerps toward the second
  bloodline's color at half the genome ratio (about 0.17);
  a full third muddies both bloodlines past reading.
- Merge slots, our version: each of the four sockets carries
  sub-slots (head: skull, ears/horns, eyes, jaw; limbs: upper,
  lower, feet/claws, wing membrane; hide: pattern, belly,
  spines; tail: base, mid, tip). Dominant parent fills about
  two thirds, other parent one third, fixed interleave so the
  preview is exact and repeatable.
- Eyes: iris from second bloodline, pupil shape from head part.
- Pattern bleed: second bloodline pattern shows on belly,
  limb tips and tail tip even when hide is dominant's.
- Signature tell: aura ring and crown already; forbidden
  pairs add gold veining through the pattern.
- Trait tell: quickblood lean, stonebelly bulk, longstride
  legs, far_voice throat, green_thumb leaf ears, tireless
  calm eyes.
- Ancestry: lineage codex feeds slot history, so a grandchild
  can show a grandparent's ears. Slots remember their source
  species, not just bloodline.

## Combination count, honest math

18 species postures x 24 part choices across 4 slots
(6 heads x 6 limbs x 6 hides x 6 tails = 1296 part sets,
gated by parents owned) x 21 signatures x pattern/tint
ratios x trait tells. Part sets alone pass a thousand;
with posture and pattern the visible combinations run to
tens of thousands before ancestry slots. Tons, as ordered,
and every one previewable exactly before confirming.

## Build order

1. Look genome data on the child at fusion confirm, derived
   deterministically from parents, parts and meal. Preview
   builds the same genome, so preview equals result.
2. Creature body reads genome: pattern spots/stripes in second
   color, ear/horn variant, eye iris, tail tip, posture blend.
3. Card shows lineage mini-tree and slot sources.
4. Lab preview turntable with parents-to-result tabs.
5. Ancestry slots across generations.
