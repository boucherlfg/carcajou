class_name Kinds
# Everything that can show up in the world. Sizes are heights in metres;
# "aspect" is width / height.

# The wolverine sizes at which the game moves from the forest to the city,
# then from the city to the whole world.
const CITY_SIZE := 4.0
const WORLD_SIZE := 1000.0

const FOOD := [
	{"zone": "forest", "name": "berry", "size": 0.12, "aspect": 1.0},
	{"zone": "forest", "name": "mushroom", "size": 0.22, "aspect": 1.0},
	{"zone": "forest", "name": "fish", "size": 0.3, "aspect": 1.8},
	{"zone": "forest", "name": "rabbit", "size": 0.42, "aspect": 1.1},
	{"zone": "forest", "name": "beaver", "size": 0.65, "aspect": 1.4},
	{"zone": "forest", "name": "bush", "size": 1.0, "aspect": 1.4},
	{"zone": "forest", "name": "deer", "size": 1.8, "aspect": 1.0},
	{"zone": "forest", "name": "moose", "size": 2.8, "aspect": 1.1},
	{"zone": "forest", "name": "tree", "size": 6.0, "aspect": 0.6},
	{"zone": "city", "name": "hydrant", "size": 0.8, "aspect": 0.7},
	{"zone": "city", "name": "car", "size": 1.5, "aspect": 2.2},
	{"zone": "city", "name": "bus", "size": 3.2, "aspect": 2.6},
	{"zone": "city", "name": "streetlight", "size": 5.0, "aspect": 0.3},
	{"zone": "city", "name": "house", "size": 9.0, "aspect": 1.2},
	{"zone": "city", "name": "shop", "size": 15.0, "aspect": 1.3},
	{"zone": "city", "name": "apartment", "size": 35.0, "aspect": 0.7},
	{"zone": "city", "name": "office", "size": 90.0, "aspect": 0.45},
	{"zone": "city", "name": "skyscraper", "size": 300.0, "aspect": 0.25},
	{"zone": "world", "name": "hill", "size": 800.0, "aspect": 2.2},
	{"zone": "world", "name": "mountain", "size": 2500.0, "aspect": 1.5},
	{"zone": "world", "name": "cloud", "size": 8000.0, "aspect": 2.0},
	{"zone": "world", "name": "island", "size": 30000.0, "aspect": 2.5},
	{"zone": "world", "name": "country", "size": 120000.0, "aspect": 1.4},
	{"zone": "world", "name": "ocean", "size": 450000.0, "aspect": 2.0},
	{"zone": "world", "name": "continent", "size": 1500000.0, "aspect": 1.4},
	{"zone": "world", "name": "moon", "size": 3500000.0, "aspect": 1.0},
]

# "from" and "to" bound the player sizes at which a danger attacks. "scale" is
# its least size compared to the wolverine, so it stays visible later on.
# A "hazard" hurts whatever its size; the others can be eaten once smaller.
const ENEMIES := {
	"trap": {"size": 0.3, "aspect": 1.8, "from": 0.8, "to": 8.0, "scale": 0.4, "hazard": true, "news": "Traps!"},
	"wasps": {"size": 0.3, "aspect": 1.3, "from": 0.7, "to": 5.0, "scale": 0.5, "hazard": true, "news": "Wasps!"},
	"bear": {"size": 1.0, "aspect": 1.9, "from": 0.6, "to": 3.0, "news": "A bear!"},
	"jeep": {"size": 1.6, "aspect": 1.84, "from": 1.5, "to": 8.0, "news": "The army is here!"},
	"police": {"size": 1.8, "aspect": 2.1, "from": 4.0, "to": 40.0, "scale": 0.6, "news": "Police!"},
	"tank": {"size": 2.6, "aspect": 2.8, "from": 3.0, "to": 30.0, "news": "Tanks!"},
	"helicopter": {"size": 3.5, "aspect": 2.0, "from": 8.0, "to": 300.0, "scale": 0.6, "news": "Helicopters!"},
	"jet": {"size": 4.0, "aspect": 1.96, "from": 10.0, "to": 2000.0, "scale": 0.5, "news": "Fighter jets!"},
	"missile": {"size": 1.0, "aspect": 3.0, "from": 30.0, "to": 5000.0, "scale": 0.35, "hazard": true, "news": "Missiles!"},
	"meteor": {"size": 1.0, "aspect": 1.0, "from": 500.0, "to": INF, "scale": 0.7, "hazard": true, "news": "Meteors!"},
	"ufo": {"size": 1.0, "aspect": 2.2, "from": 1500.0, "to": INF, "scale": 0.7, "news": "Aliens!"},
}


static func zone(player_size: float) -> String:
	if player_size < CITY_SIZE:
		return "forest"
	return "city" if player_size < WORLD_SIZE else "world"


# What can be found in a zone. The world still has cities in it.
static func food_in(zone_name: String) -> Array:
	return FOOD.filter(func(kind: Dictionary) -> bool:
		return kind["zone"] == zone_name or (zone_name == "world" and kind["zone"] == "city"))
