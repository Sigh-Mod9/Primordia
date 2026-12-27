extends Node

const UPGRADES_PATH := "res://data/upgrades.json"
const STAGES_PATH := "res://data/stages.json"
const COMBAT_PATH := "res://data/combat.json"
const START_VISION := 78.0
const START_SPEED := 52.0
const START_HP := 3
const START_MAGNET := 10.0

var upgrades: Array[Dictionary] = []
var stages: Array[Dictionary] = []
var combat: Dictionary = {}
var start_stage_id := "pixel"
var stacks: Dictionary = {}
var hearts_per_compound: int = 9
var hit_invuln: float = 1.0

var hp: int = START_HP
var max_hp: int = START_HP
var speed: float = START_SPEED
var vision: float = START_VISION
var magnet: float = START_MAGNET
var sting: int = 0
var eat_xp_bonus: int = 0
var has_flagellum: bool = false
var has_mouth: bool = false

var xp: int = 0
var level: int = 1
var xp_to_next: int = 8
var pending_level_ups: int = 0
var wave: int = 1
var survived_time: float = 0.0
var food_eaten: int = 0
var microbes_eaten: int = 0
var run_active: bool = false
var evolved_to_fish: bool = false
var last_cause: String = ""

var stage_id: String = "pixel"
var cube_count: int = 1
var invert_from_stage: String = ""

func _ready() -> void:
	_load_upgrades()
	_load_stages()
	_load_combat()
	reset_run()


func _load_upgrades() -> void:
	upgrades.clear()
	if not FileAccess.file_exists(UPGRADES_PATH):
		push_error("Missing upgrades file: %s" % UPGRADES_PATH)
		return
	var file := FileAccess.open(UPGRADES_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("upgrades"):
		push_error("Upgrade data is not a dictionary with an upgrades array.")
		return
	for item in parsed["upgrades"]:
		if typeof(item) == TYPE_DICTIONARY:
			upgrades.append(item)


func _load_stages() -> void:
	stages.clear()
	if not FileAccess.file_exists(STAGES_PATH):
		push_error("Missing stages file: %s" % STAGES_PATH)
		return
	var file := FileAccess.open(STAGES_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("stages"):
		push_error("Stage data is not a dictionary with a stages array.")
		return
	start_stage_id = str(parsed.get("start_stage", "pixel"))
	for item in parsed["stages"]:
		if typeof(item) == TYPE_DICTIONARY:
			stages.append(item)


func _load_combat() -> void:
	combat.clear()
	if not FileAccess.file_exists(COMBAT_PATH):
		push_error("Missing combat file: %s" % COMBAT_PATH)
		return
	var file := FileAccess.open(COMBAT_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Combat data is not a dictionary.")
		return
	combat = parsed
	hearts_per_compound = int(combat.get("hearts_per_compound", 9))
	hit_invuln = float(combat.get("hit_invuln", 1.0))


func start_hearts() -> int:
	return int(combat.get("start_hearts", START_HP))


func enemy_data(kind_name: String) -> Dictionary:
	var enemies: Dictionary = combat.get("enemies", {})
	var data: Variant = enemies.get(kind_name, {})
	if typeof(data) == TYPE_DICTIONARY:
		return data
	return {}


func food_xp(with_mouth: bool) -> int:
	if with_mouth:
		return int(combat.get("mouth_food_xp", 2))
	return int(combat.get("food_xp", 1))


func glow_xp() -> int:
	return food_xp(false) * int(combat.get("glow_xp_multiplier", 5))


func reset_run() -> void:
	stacks.clear()
	max_hp = start_hearts()
	hp = max_hp
	speed = START_SPEED
	vision = START_VISION
	magnet = START_MAGNET
	sting = 0
	eat_xp_bonus = 0
	has_flagellum = false
	has_mouth = false
	xp = 0
	level = 1
	xp_to_next = 8
	pending_level_ups = 0
	wave = 1
	survived_time = 0.0
	food_eaten = 0
	microbes_eaten = 0
	run_active = true
	evolved_to_fish = false
	last_cause = ""
	stage_id = start_stage_id
	cube_count = int(get_stage(stage_id).get("start_cubes", 1))
	invert_from_stage = ""


func get_stage(id: String = "") -> Dictionary:
	var lookup := stage_id if id == "" else id
	for stage in stages:
		if str(stage.get("id", "")) == lookup:
			return stage
	return {}


func add_cube(amount: int = 1) -> void:
	cube_count += amount


func parts_ready_for_stage(stage: Dictionary = {}) -> bool:
	var data := get_stage() if stage.is_empty() else stage
	for req in data.get("requires_parts", []):
		var req_id := str(req)
		if req_id == "flagellum" and not has_flagellum:
			return false
		if req_id == "mouth" and not has_mouth:
			return false
	return true


func can_invert() -> bool:
	var stage := get_stage()
	var next_id := str(stage.get("inverts_into", ""))
	if next_id == "":
		return false
	if cube_count < int(stage.get("cube_threshold", 999)):
		return false
	return parts_ready_for_stage(stage)


func can_auto_invert() -> bool:
	return can_invert() and bool(get_stage().get("auto_invert", false))


func can_evolve() -> bool:
	return stage_id == "cell" and can_invert() and not evolved_to_fish


func begin_invert() -> String:
	var next_id := str(get_stage().get("inverts_into", ""))
	if next_id == "":
		return stage_id
	invert_from_stage = stage_id
	stage_id = next_id
	var next_stage := get_stage()
	cube_count = max(cube_count, int(next_stage.get("start_cubes", cube_count)))
	if next_id == "fish":
		evolved_to_fish = true
	return next_id


func add_xp(amount: int) -> bool:
	xp += amount
	var leveled := false
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		pending_level_ups += 1
		add_cube(1)
		max_hp += 1
		hp = max_hp
		xp_to_next = int(round(8.0 + pow(float(level), 1.45) * 4.0))
		leveled = true
	return leveled


func pick_upgrade_choices(count: int = 3) -> Array[Dictionary]:
	var eligible: Array[Dictionary] = []
	for upgrade in upgrades:
		if _is_eligible(upgrade):
			eligible.append(upgrade)

	var choices: Array[Dictionary] = []
	if can_evolve():
		var evo := get_upgrade("evolve_fish")
		if not evo.is_empty():
			choices.append(evo)

	var pool := eligible.duplicate()
	while choices.size() < count and not pool.is_empty():
		var picked := _weighted_pick(pool)
		choices.append(picked)
		pool.erase(picked)

	choices.shuffle()
	return choices


func apply_upgrade(upgrade_id: String) -> void:
	var upgrade := get_upgrade(upgrade_id)
	if upgrade.is_empty():
		return
	stacks[upgrade_id] = int(stacks.get(upgrade_id, 0)) + 1
	var effects: Dictionary = upgrade.get("effects", {})
	if effects.has("vision"):
		vision += float(effects["vision"])
	if effects.has("speed"):
		speed += float(effects["speed"])
	if effects.has("magnet"):
		magnet += float(effects["magnet"])
	if effects.has("max_hp"):
		max_hp += int(effects["max_hp"])
		hp = mini(max_hp, hp + int(effects["max_hp"]))
	if effects.has("sting"):
		sting += int(effects["sting"])
	if effects.has("eat_xp"):
		eat_xp_bonus += int(effects["eat_xp"])
	if bool(effects.get("flagellum", false)):
		has_flagellum = true
	if bool(effects.get("mouth", false)):
		has_mouth = true
	if str(upgrade.get("kind", "")) != "evolve":
		add_cube(1)
	if pending_level_ups > 0:
		pending_level_ups -= 1


func get_upgrade(upgrade_id: String) -> Dictionary:
	for upgrade in upgrades:
		if str(upgrade.get("id", "")) == upgrade_id:
			return upgrade
	return {}


func _is_eligible(upgrade: Dictionary) -> bool:
	var upgrade_id := str(upgrade.get("id", ""))
	if str(upgrade.get("kind", "")) == "evolve":
		return false
	var max_stacks := int(upgrade.get("max_stacks", 1))
	if int(stacks.get(upgrade_id, 0)) >= max_stacks:
		return false
	if int(upgrade.get("min_level", 1)) > level:
		return false
	for req in upgrade.get("requires", []):
		var req_id := str(req)
		if req_id == "flagellum" and not has_flagellum:
			return false
		if req_id == "mouth" and not has_mouth:
			return false
		if req_id != "flagellum" and req_id != "mouth" and int(stacks.get(req_id, 0)) <= 0:
			return false
	return true


func _weighted_pick(pool: Array[Dictionary]) -> Dictionary:
	var total := 0.0
	var weights: Array[float] = []
	for upgrade in pool:
		var w := float(upgrade.get("weight", 1))
		if vision < 110.0 and upgrade.has("early_vision_weight"):
			w = float(upgrade["early_vision_weight"])
		weights.append(w)
		total += w
	var roll := randf() * total
	var acc := 0.0
	for i in pool.size():
		acc += weights[i]
		if roll <= acc:
			return pool[i]
	return pool[pool.size() - 1]
