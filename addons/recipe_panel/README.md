# Recipe Panel

Generic recipe list + detail panel: dictionaries in, signals
out, zero dependencies. Craftable-only and search filters,
missing-material highlighting, station/time/output display.

## Install (one line)

```gdscript
var panel = RecipePanel.install(self, {"title": "Recipes"})
```

Then connect `craft_requested(id)`, `recipe_selected(id)`,
`closed` and call `panel.set_recipes([{...}, {...}])`. Each
recipe is `{id, title, description, inputs: [{label, have,
need}], output_label, can_craft, station, time}`; every field
is optional and malformed entries are repaired or skipped.
Explicit `can_craft: false` blocks; missing materials always
block. The host owns inventories and refreshes have-counts by
calling `set_recipes` again.

Tests: `tests/test_toolkit_choice.gd`.

See also `crafting`: crafting owns the recipe data and the
atomic craft, recipe_panel only displays and requests.
