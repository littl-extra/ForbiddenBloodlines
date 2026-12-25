# talk_bubble

Speech bubbles for nearby non-fighting characters:
runic and unintelligible, with noticeable ? and !
and mood emoji (surprise, confusion, laugh). No
floating words; nothing inside is readable.

- `TalkBubbleToolkit.build(host, height = 2.55)`:
  one hidden billboard bubble above the head.
- `roll_content(rng)` returns `{kind, text}`; kinds
  runic/question/exclaim/surprise/confusion/laugh,
  weighted so runic talk dominates.
- `show_content(bubble, content, now)` pops it in;
  `tick(bubble, now)` per frame holds then fades it
  out over `LIFE_SEC`. Caller clock seconds.
- Shape texture is drawn in code and cached; emoji
  keep their colors, runes/symbols render dark.

Install: copy the folder, one preload line.
Tested by `tests/test_talk_bubble.gd`.
