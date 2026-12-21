extends RefCounted
## Stable IDs are shared with snapshots. The resident never enters the roster.
const IDS = ["rudder","bloomie","slyder","figby","ripple"]
const NAMES = ["Rudder Tidewell","Bloomie Meadowbell","Slyder Redfern","Figby Honeywick","Ripple Seabrook","Pip Copperbolt"]
const ROLES = ["Captain","Naturalist","Treasure hunter","Storyteller","Marine explorer"]
const INTRO = [
	"I’ll steer us home. Wave if you spot a sail!",
	"I study nature. Let’s see who lives in a daisy.",
	"I follow treasure maps. Can you find the secret trail?",
	"Every adventure makes a good story. Let’s find one!",
	"I explore the sea. Let’s scoot down to the beach!"
]
const FUR = [
	["b65939","8a412c","d77948","885543"],
	["fff0d8","f6c8ad","cdbfb5","e7bd88"],
	["ed6622","ba4e29","fa8835","dc764c"],
	["d98239","b36838","ebac55","92593b"],
	["bcbdd3","97a7bd","c7c7c3","9797b0"],
	["273355"]
]
const ACCENT = [
	["ed3533","139797","f38326"],
	["ff675a","ef8a24","35978c"],
	["922e69","53489a","b33445"],
	["ffb71a","e59920","e98836"],
	["00beba","098dba","397ec7"],
	["ffbe0a"]
]
const TRIM = ["Scarf","Sneakers","Headband","Cardigan","Goggles"]
const EXPRESSIONS = ["neutral","happy","delighted","curious","thinking","surprised","determined","encouraging"]

static func defaults() -> Dictionary:
	return {"id":"rudder","colors":{}}

static func valid(value) -> bool:
	if value is not Dictionary or value.size()!=2 or value.get("id") not in IDS or value.get("colors") is not Dictionary:
		return false
	for key in value.colors:
		var pair=value.colors[key]
		if key not in IDS or pair is not Array or pair.size()!=2: return false
		for i in 2:
			var n=pair[i]
			if not (n is int or n is float) or not is_finite(n) or n!=floor(n) or n<0 or n>=[4,3][i]:
				return false
			pair[i]=int(n)
	return true
