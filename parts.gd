class_name Parts
# Body parts torn from other predators. One can be worn in each slot.
const SLOTS := ["head", "claws", "legs", "back", "tail"]
const TITLE := {"head": "Head", "claws": "Claws", "legs": "Legs", "back": "Back", "tail": "Tail"}
# era: the era it drops in, modern if not given. After an era you keep one part, the heirloom, and lose the rest.
# icon: which piece of which animal stands for it
const ALL := {
	"fangs": {name = "Wolf Fangs", from = "wolf", slot = "head", does = "Wounds bleed for 1 extra damage", icon = "head"},
	"jaws": {name = "Croc Jaws", from = "croc", slot = "head", does = "Every third hit bites for 3", icon = "head"},
	"mane": {name = "Lion Mane", from = "lion", slot = "head", does = "More blood per hit. Finishers heal 2", icon = "head"},
	"talons": {name = "Eagle Talons", from = "eagle", slot = "claws", does = "In the air, aim down and claw to hit for 3", icon = "leg"},
	"paws": {name = "Bear Paws", from = "bear", slot = "claws", does = "Hit for 2, reach further, swing slower", icon = "leg"},
	"wolflegs": {name = "Wolf Legs", from = "wolf", slot = "legs", does = "Run faster", icon = "leg"},
	"lionlegs": {name = "Lion Legs", from = "lion", slot = "legs", does = "Jump higher", icon = "leg"},
	"wings": {name = "Eagle Wings", from = "eagle", slot = "back", does = "Jump again in mid-air. Hold to glide", icon = "wing"},
	"hide": {name = "Croc Hide", from = "croc", slot = "back", does = "Blocks one hit every 12 seconds", icon = "front"},
	"frost": {name = "Polar Paws", from = "polar", slot = "claws", does = "Hits chill: enemies move at half speed", icon = "leg"},
	"dragonlegs": {name = "Dragon Legs", from = "komodo", slot = "legs", does = "Cling to walls without sliding", icon = "leg"},
	"fin": {name = "Shark Fin", from = "shark", slot = "back", does = "Pounce hits for 3. Swim faster", icon = "tail"},
	"leotail": {name = "Leopard Tail", from = "leopard", slot = "tail", does = "Pounce again almost at once", icon = "tail"},
	"tail": {name = "Croc Tail", from = "croc", slot = "tail", does = "Also strikes behind you", icon = "tail"},
	"maw": {name = "Gulper Maw", from = "gulper", slot = "head", does = "Every second kill heals 1", icon = "head", era = "swamp"},
	"eyes": {name = "Dragonfly Eyes", from = "fly", slot = "head", does = "Attacks near you slow down, every 5 seconds", icon = "head", era = "swamp"},
	"pincers": {name = "Scorpion Pincers", from = "scorp", slot = "claws", does = "Small prey you hit is held still", icon = "leg", era = "swamp"},
	"queenclaw": {name = "Queen's Claws", from = "queen", slot = "claws", does = "Hit for 2, and straight through armour", icon = "leg", era = "swamp"},
	"pedelegs": {name = "Hundred Legs", from = "pede", slot = "legs", does = "Walk into a wall to climb it. Let go to hang still", icon = "leg", era = "swamp"},
	"flywings": {name = "Dragonfly Wings", from = "fly", slot = "back", does = "Hold jump in the air to hover", icon = "wing", era = "swamp"},
	"plates": {name = "Pede Plates", from = "pede", slot = "back", does = "Slam hits for 3, much wider", icon = "front", era = "swamp"},
	"sting": {name = "Scorpion Sting", from = "scorp", slot = "tail", does = "Also stabs ahead, past your claws", icon = "tail", era = "swamp"},
	"eeltail": {name = "Gulper Tail", from = "gulper", slot = "tail", does = "Swim faster. Leap high out of water", icon = "tail", era = "swamp"},
}
const CHANCE := {"wolf": 0.35, "eagle": 0.45, "croc": 0.6, "lion": 0.75, "bear": 1.0, "polar": 1.0, "komodo": 0.5, "shark": 0.5, "leopard": 0.45,
	"fly": 0.4, "scorp": 0.4, "pede": 0.7, "gulper": 0.55, "queen": 1.0}

static func era(id: String) -> String:
	return ALL[id].get("era", "modern")

# Picks a part this animal can still give, or "". luck grows with every kill that gave nothing.
static func roll(kind: String, owned: Array, luck: float) -> String:
	var can: Array = ALL.keys().filter(func(k): return ALL[k].from == kind and k not in owned)
	if can.is_empty() or randf() > CHANCE[kind] + luck: return ""
	return can.pick_random()
