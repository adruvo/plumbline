class_name FeatKeeper
extends RefCounted
## Hands out achievements. They are always kept in the profile on this device and shown with
## a toast; they go to the platform only when it may be written to (not on the test app id,
## see GameConfig.may_write_to_platform). AchievementRules decides who earned what.


## Looks for new achievements. Returns how many there were.
static func check(profile: Profile, sim: MineSim = null) -> int:
	var fresh: PackedStringArray = AchievementRules.grant(profile, sim)
	for id: String in fresh:
		var name: String = TranslationServer.translate(id)
		Events.toast_requested.emit(TranslationServer.translate("TOAST_ACHIEVEMENT") % name)
	if not fresh.is_empty():
		push(profile)
	return fresh.size()


## Sends every achievement of the profile to the platform, for those earned while it could
## not be written to. Unlocking twice does nothing on either backend.
static func push(profile: Profile) -> void:
	if not may_write():
		return
	for id: String in profile.feats:
		if not Platform.backend.is_achievement_unlocked(id):
			Platform.backend.unlock_achievement(id)
	Platform.backend.store_stats()


static func may_write() -> bool:
	return GameConfig.may_write_to_platform(Platform.backend.backend_name())
