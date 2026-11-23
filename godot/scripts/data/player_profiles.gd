extends RefCounted

const PROGRESS := "progress"
const UNLOCKED := "unlocked"
const IDS := [PROGRESS, UNLOCKED]

static func path_for(path: String, profile: String) -> String:
	if profile == PROGRESS: return path
	var suffix := path.get_extension()
	return path.get_basename() + ".unlocked." + suffix if not suffix.is_empty() else path + ".unlocked"

static func allows_sandbox(profile: String) -> bool:
	return profile == UNLOCKED
