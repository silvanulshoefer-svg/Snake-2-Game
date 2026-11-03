class_name SnakeMusicBeatClock
extends RefCounted
## Musical grid of the original offline compositions. No wall-clock integration,
## timers, decoding or audio analysis: the caller supplies hardware playback time.

const TRACKS := {
	"cyber": {"bpm":112.0,"beats_per_bar":4,"bars":32,"offset":0.0},
	"jungle": {"bpm":108.0,"beats_per_bar":4,"bars":32,"offset":0.0},
	"space": {"bpm":84.0,"beats_per_bar":4,"bars":24,"offset":0.0},
	"retro": {"bpm":128.0,"beats_per_bar":4,"bars":36,"offset":0.0},
	"volcano": {"bpm":132.0,"beats_per_bar":4,"bars":36,"offset":0.0},
	"underwater": {"bpm":96.0,"beats_per_bar":4,"bars":32,"offset":0.0},
	"menu": {"bpm":112.0,"beats_per_bar":4,"bars":32,"offset":0.0},
	"shop": {"bpm":104.0,"beats_per_bar":4,"bars":32,"offset":0.0},
	"boss10": {"bpm":140.0,"beats_per_bar":4,"bars":36,"offset":0.0},
	"boss20": {"bpm":156.0,"beats_per_bar":4,"bars":40,"offset":0.0},
}

static func inactive() -> Dictionary:
	return {"active":false,"track_id":"","bpm":0.0,"beats_per_bar":4,
		"beat_phase":0.0,"beat_index":0,"bar_phase":0.0,"bar_index":0,
		"pulse":0.0,"downbeat":0.0,"half_pulse":0.0,"bass_pulse":0.0,"position_seconds":0.0}

static func position_snapshot(id: String, audible_position: float, duration: float) -> Dictionary:
	if not TRACKS.has(id) or not is_finite(audible_position) or not is_finite(duration) or duration <= 0.0:
		return inactive()
	var metadata: Dictionary = TRACKS[id]
	var position: float = fposmod(audible_position,duration)
	var quarter: float = maxf(0.0,position-float(metadata.offset))*float(metadata.bpm)/60.0
	var beat_index: int = floori(quarter)
	var beat_phase: float = fposmod(quarter,1.0)
	var beats: int = int(metadata.beats_per_bar)
	var bar_phase: float = fposmod(quarter/float(beats),1.0)
	# A short symmetric envelope peaks precisely on the audible beat. It rises
	# gently before the onset and remains continuous across a full-bar loop.
	var pulse: float = _accent(beat_phase,0.145)
	var downbeat: float = _accent(bar_phase,0.145/float(beats))
	return {"active":true,"track_id":id,"bpm":float(metadata.bpm),"beats_per_bar":beats,
		"beat_phase":beat_phase,"beat_index":beat_index,"bar_phase":bar_phase,
		"bar_index":floori(quarter/float(beats)),"pulse":pulse,"downbeat":downbeat,
		"half_pulse":_accent(fposmod(quarter*2.0,1.0),0.12),
		"bass_pulse":0.35*pulse+0.65*_accent(fposmod(quarter/2.0,1.0),0.145/2.0),"position_seconds":position}

static func _accent(phase: float, width: float) -> float:
	var distance: float = minf(phase,1.0-phase)/width
	return exp(-distance*distance)
