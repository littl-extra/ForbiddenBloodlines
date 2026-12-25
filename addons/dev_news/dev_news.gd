extends RefCounted
## Dev News (Micheal 2026-12-22): short game
## description and the home for update notes on
## the title screen. Add new updates at the top
## of the Updates list. Keep discovery-layer
## secrets out; this is player-facing copy.
## Install: one preload line.

static func text(version: String) -> String:
	return "Dev News

" \
		+ "Build a self-sustaining creature empire. " \
		+ "Capture wild beasts by hand, put them to " \
		+ "work on your farm, and fuse their " \
		+ "bloodlines into a squad strong enough " \
		+ "to overthrow the Warlords of the Astral " \
		+ "Spire.

" \
		+ "Automation is earned. Hands first.

" \
		+ "Updates

" \
		+ "Build " + version + "
" \
		+ "First Dev News post. Updates will land here."
