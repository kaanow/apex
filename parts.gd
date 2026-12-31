class_name Parts
# Body parts torn from other predators. One can be worn in each slot, on top of the heirlooms.
const SLOTS := ["head", "claws", "legs", "back", "tail"]
const TITLE := {"head": "Head", "claws": "Claws", "legs": "Legs", "back": "Back", "tail": "Tail"}
# era: the era it drops in, modern if not given. After an era you keep one part, the heirloom, always on from then, and lose the rest.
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
	"horns": {name = "Bull Horns", from = "carno", slot = "head", does = "Pounce hits for 2 and stuns", icon = "head", era = "dino"},
	"rexjaws": {name = "Tyrant Jaws", from = "rex", slot = "head", does = "Every fourth hit bites for 5", icon = "head", era = "dino"},
	"sickle": {name = "Sickle Claws", from = "rap", slot = "claws", does = "The first cut on unhurt prey does 3", icon = "leg", era = "dino"},
	"raplegs": {name = "Raptor Legs", from = "rap", slot = "legs", does = "Run faster and jump higher, a little of each", icon = "leg", era = "dino"},
	"pwings": {name = "Sail Wings", from = "ptero", slot = "back", does = "Hold jump to glide, faster than you run", icon = "wing", era = "dino"},
	"mosatail": {name = "Mosasaur Tail", from = "mosa", slot = "tail", does = "Also strikes behind you, for 2", icon = "tail", era = "dino"},
	"sabres": {name = "Sabre Teeth", from = "smilo", slot = "head", does = "Big prey staggers early. Not guardians", icon = "head", era = "ice"},
	"packjaws": {name = "Dire Jaws", from = "dire", slot = "head", does = "After a kill, hit for 1 more for 8 seconds", icon = "head", era = "ice"},
	"giantpaws": {name = "Giant's Paws", from = "shortface", slot = "claws", does = "Hit for 3, but swing slowly", icon = "leg", era = "ice"},
	"snowlegs": {name = "Dire Legs", from = "dire", slot = "legs", does = "Never slip on ice. Run faster", icon = "leg", era = "ice"},
	"terawings": {name = "Condor Wings", from = "tera", slot = "back", does = "Three small wingbeats in the air", icon = "wing", era = "ice"},
	"blubber": {name = "Seal Blubber", from = "seal", slot = "back", does = "Heal twice as fast", icon = "torso", era = "ice"},
	"lens": {name = "Heat-Ray", from = "flyer", slot = "head", does = "Claws throw a flash of heat", icon = "head", era = "stars"},
	"calipers": {name = "Steel Claw", from = "handler", slot = "claws", does = "Hit for 2 and reach further", icon = "leg", era = "stars"},
	"stilts": {name = "Moon Legs", from = "selenite", slot = "legs", does = "Jump as if you weighed nothing", icon = "leg", era = "stars"},
	"shield": {name = "Moon Shell", from = "selenite", slot = "back", does = "Blocks one hit every 6 seconds", icon = "front", era = "stars"},
	"ribbon": {name = "Martian Whips", from = "handler", slot = "tail", does = "Every hit gives twice the blood", icon = "tail", era = "stars"},
}
const CHANCE := {"wolf": 0.35, "eagle": 0.45, "croc": 0.6, "lion": 0.75, "bear": 1.0, "polar": 1.0, "komodo": 0.5, "shark": 0.5, "leopard": 0.45,
	"fly": 0.4, "scorp": 0.4, "pede": 0.7, "gulper": 0.55, "queen": 1.0,
	"rap": 0.4, "carno": 0.7, "ptero": 0.45, "mosa": 0.6, "rex": 1.0, "dire": 0.4, "smilo": 0.65, "tera": 0.45, "seal": 0.6, "shortface": 1.0,
	"flyer": 0.45, "handler": 0.45, "selenite": 0.8, "tripod": 0.0}

static func era(id: String) -> String:
	return ALL[id].get("era", "modern")

# Picks a part this animal can still give, or "". luck grows with every kill that gave nothing.
static func roll(kind: String, owned: Array, luck: float, now := "") -> String:   # now: only parts of this era
	var can: Array = ALL.keys().filter(func(k): return ALL[k].from == kind and k not in owned and (now == "" or era(k) == now))
	if can.is_empty() or randf() > CHANCE[kind] + luck: return ""
	return can.pick_random()
