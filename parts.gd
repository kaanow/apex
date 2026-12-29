class_name Parts
# Body parts torn from other predators. One can be worn in each slot.
const SLOTS := ["head", "claws", "legs", "back", "tail"]
const TITLE := {"head": "Head", "claws": "Claws", "legs": "Legs", "back": "Back", "tail": "Tail"}
# icon: which piece of which animal stands for it
const ALL := {
	"fangs": {name = "Wolf Fangs", from = "wolf", slot = "head", does = "Wounds bleed for 1 extra damage", icon = "head"},
	"jaws": {name = "Croc Jaws", from = "croc", slot = "head", does = "Every third hit bites for 3", icon = "head"},
	"mane": {name = "Lion Mane", from = "lion", slot = "head", does = "More blood per hit. Finishers heal 2", icon = "head"},
	"talons": {name = "Eagle Talons", from = "eagle", slot = "claws", does = "Downward claws hit for 3", icon = "leg"},
	"paws": {name = "Bear Paws", from = "bear", slot = "claws", does = "Hit for 2, reach further, swing slower", icon = "leg"},
	"wolflegs": {name = "Wolf Legs", from = "wolf", slot = "legs", does = "Run faster", icon = "leg"},
	"lionlegs": {name = "Lion Legs", from = "lion", slot = "legs", does = "Jump higher", icon = "leg"},
	"wings": {name = "Eagle Wings", from = "eagle", slot = "back", does = "Jump again in mid-air. Hold to glide", icon = "wing"},
	"hide": {name = "Croc Hide", from = "croc", slot = "back", does = "Blocks one hit every 12 seconds", icon = "front"},
	"tail": {name = "Croc Tail", from = "croc", slot = "tail", does = "Also strikes behind you", icon = "tail"},
}
const CHANCE := {"wolf": 0.35, "eagle": 0.45, "croc": 0.6, "lion": 0.75, "bear": 1.0}

# Picks a part this animal can still give, or "". luck grows with every kill that gave nothing.
static func roll(kind: String, owned: Array, luck: float) -> String:
	var can: Array = ALL.keys().filter(func(k): return ALL[k].from == kind and k not in owned)
	if can.is_empty() or randf() > CHANCE[kind] + luck: return ""
	return can.pick_random()
