extends RefCounted
## Release gate: what a store release build may show before the
## services behind it exist. Billing, rewarded ads, and Play
## Games sign-in are not wired yet (no SDK, internet permission
## off), so a release build hides their entry points instead of
## shipping placeholder purchase/ad/sign-in UI to Play, where it
## reads as misleading content. Debug and editor builds keep
## every surface visible: that is Micheal's phone and the pins.
##
## Flipping a WIRED flag is the wiring landing, never a display
## tweak: the same landing must add the SDK, the internet
## permission, the privacy policy, and the data-safety / ads /
## IAP declarations in docs/PLAY_STORE.md. The pin
## (tests/test_release_gate_privacy.gd) fails if a flag flips
## while the preset still says internet=false.
##
## One preload line per caller; delete the line and the call
## sites to uninstall. No autoload, no reach into game state:
## callers pass the one fact the gate needs (entitlement owned).

const BILLING_WIRED := false
const ADS_WIRED := false
const PLAY_GAMES_WIRED := false

## Privacy contact (Micheal 2026-12-22). One address for
## the hosted policy draft, Play Console listing, and the
## title Privacy overlay, so the three cannot drift.
const PRIVACY_CONTACT := "littlextra.llc@gmail.com"

## In-app privacy summary, shown in Settings. Must stay true:
## saves are local user:// files, nothing leaves the device.
const PRIVACY_SUMMARY := "Privacy: no account, no ads, " \
	+ "no tracking. Your progress is saved only on this " \
	+ "device and is never sent anywhere. Uninstalling " \
	+ "the game deletes it."


## Release template build (the Play AAB, a release APK/web
## export). Editor and debug exports are not release builds.
static func is_release_build() -> bool:
	return not OS.is_debug_build()


## Cash offers (Gem Store) show in release only once billing
## can actually charge and grant.
static func cash_store_visible(release_build: bool,
		billing_wired: bool = BILLING_WIRED) -> bool:
	return not release_build or billing_wired


## Rewarded-ad entry points show in release only once an ad
## SDK can actually play one, or when Remove Ads is owned:
## then the claim is real with no ad at all, same caps.
static func ad_rewards_visible(release_build: bool,
		remove_ads_owned: bool = false,
		ads_wired: bool = ADS_WIRED) -> bool:
	return not release_build or ads_wired or remove_ads_owned


## Profile sign-in line. Release builds must not imply a
## Google Play sign-in that does not exist; they say where
## progress actually lives. The hook text stays for the day
## Play Games wires in (and for debug builds today).
static func profile_state_text(signed_in: bool,
		release_build: bool,
		play_games_wired: bool = PLAY_GAMES_WIRED) -> String:
	if release_build and not play_games_wired:
		return "Local scavenger · progress stays on this device"
	return "Google Play · Signed in" if signed_in \
		else "Google Play · Not signed in"


## Play Console data-safety answers, derived from what is
## wired so the form can never drift from the build. Today:
## nothing collected, nothing shared, no account, local only.
static func data_safety_for(billing_wired: bool,
		ads_wired: bool, play_games_wired: bool) -> Dictionary:
	var any_service := billing_wired or ads_wired \
		or play_games_wired
	return {
		"collects_data": any_service,
		"shares_data": ads_wired or play_games_wired,
		"account_required": false,
		"internet_required": any_service,
		"ads": ads_wired,
		"in_app_purchases": billing_wired,
		"local_save_only": not any_service,
		"data_deleted_on_uninstall": true,
	}


static func data_safety() -> Dictionary:
	return data_safety_for(BILLING_WIRED, ADS_WIRED,
		PLAY_GAMES_WIRED)


## Current-build conveniences for call sites.
static func cash_store_visible_now() -> bool:
	return cash_store_visible(is_release_build())


static func ad_rewards_visible_now(
		remove_ads_owned: bool = false) -> bool:
	return ad_rewards_visible(is_release_build(),
		remove_ads_owned)


static func profile_state_text_now(signed_in: bool) -> String:
	return profile_state_text(signed_in, is_release_build())
