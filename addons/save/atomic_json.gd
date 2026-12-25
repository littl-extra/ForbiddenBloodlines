extends "res://addons/atomic_json/atomic_json.gd"
## Compatibility shim: the logic moved to the atomic_json leaf
## addon so procgen, input, localization and services stop
## coupling to the whole save folder (and the save<->procgen
## cycle breaks). New code preloads
## res://addons/atomic_json/atomic_json.gd; write/read here are
## inherited unchanged.
