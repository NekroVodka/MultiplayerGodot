class_name GameCatalog
extends RefCounted

## Loads the canonical JSON catalog into typed data objects, indexes them by id
## and validates all references and rule constraints.
##
## This class has no scene or render dependency. It is safe to use in headless
## tests and in the pure-logic phase.

const SCHEMA_VERSION := 1
const DEFAULT_PATH := "res://data/catalog.json"
const STANDARD_SQUAD_SIZE := 3
const STANDARD_DECK_SIZE := 9
const TIMELINE_MIN := 1
const TIMELINE_MAX := 10

const EFFECT_OPS := [
	"stat_modifier",
	"damage_modifier",
	"heal",
	"move",
	"apply_status",
	"gain_resource",
	"attack",
	"draw_cards",
]
const STAT_NAMES := ["strength", "speed", "accuracy", "damage", "shield"]
const DURATIONS := ["this_attack", "this_activation", "phase", "game"]
const TARGETS := ["self", "attacker", "defender", "ally", "enemy", "target"]
const STATUSES := ["disarm", "fracture", "slow"]
const RESOURCES := ["energy", "shield_upgrade", "speed_upgrade", "strength_upgrade"]
const MOVE_KINDS := ["advance", "dash", "move", "reposition", "push", "pull"]

var schema_version: int = 0
var load_errors: Array[String] = []

var _errors: Array[String] = []
var _units: Dictionary = {}
var _weapons: Dictionary = {}
var _abilities: Dictionary = {}
var _cards: Dictionary = {}
var _squads: Dictionary = {}
var _scenarios: Dictionary = {}

var _unit_order: Array[String] = []
var _weapon_order: Array[String] = []
var _ability_order: Array[String] = []
var _card_order: Array[String] = []
var _squad_order: Array[String] = []
var _scenario_order: Array[String] = []


static func load_default() -> GameCatalog:
	var catalog := GameCatalog.new()
	catalog.load_from_file(DEFAULT_PATH)
	return catalog


func load_from_file(path: String = DEFAULT_PATH) -> Array[String]:
	_reset()
	if not FileAccess.file_exists(path):
		_error("Catalog file not found: %s" % path)
		load_errors = _errors.duplicate()
		return load_errors
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges().is_empty():
		_error("Catalog file is empty: %s" % path)
		load_errors = _errors.duplicate()
		return load_errors
	_parse_text(text, path)
	load_errors = _errors.duplicate()
	return load_errors


func load_from_string(text: String, source: String = "<memory>") -> Array[String]:
	_reset()
	_parse_text(text, source)
	load_errors = _errors.duplicate()
	return load_errors


# ----------------------------------------------------------------
# Typed accessors
# ----------------------------------------------------------------

func get_unit(unit_id: String) -> UnitData:
	if _units.has(unit_id):
		return _units[unit_id]
	return null


func get_weapon(weapon_id: String) -> WeaponData:
	if _weapons.has(weapon_id):
		return _weapons[weapon_id]
	return null


func get_ability(ability_id: String) -> AbilityData:
	if _abilities.has(ability_id):
		return _abilities[ability_id]
	return null


func get_card(card_id: String) -> TacticsCardData:
	if _cards.has(card_id):
		return _cards[card_id]
	return null


func get_squad(squad_id: String) -> SquadData:
	if _squads.has(squad_id):
		return _squads[squad_id]
	return null


func get_scenario(scenario_id: String) -> ScenarioData:
	if _scenarios.has(scenario_id):
		return _scenarios[scenario_id]
	return null


func get_units() -> Array[UnitData]:
	var result: Array[UnitData] = []
	for unit_id in _unit_order:
		result.append(_units[unit_id])
	return result


func get_weapons() -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for weapon_id in _weapon_order:
		result.append(_weapons[weapon_id])
	return result


func get_abilities() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	for ability_id in _ability_order:
		result.append(_abilities[ability_id])
	return result


func get_cards() -> Array[TacticsCardData]:
	var result: Array[TacticsCardData] = []
	for card_id in _card_order:
		result.append(_cards[card_id])
	return result


func get_squads() -> Array[SquadData]:
	var result: Array[SquadData] = []
	for squad_id in _squad_order:
		result.append(_squads[squad_id])
	return result


func get_scenarios() -> Array[ScenarioData]:
	var result: Array[ScenarioData] = []
	for scenario_id in _scenario_order:
		result.append(_scenarios[scenario_id])
	return result


func get_units_by_faction(faction: String) -> Array[UnitData]:
	var wanted := faction.to_lower()
	var result: Array[UnitData] = []
	for unit_id in _unit_order:
		var unit: UnitData = _units[unit_id]
		if unit.faction.to_lower() == wanted:
			result.append(unit)
	return result


func get_squads_by_faction(faction: String) -> Array[SquadData]:
	var wanted := faction.to_lower()
	var result: Array[SquadData] = []
	for squad_id in _squad_order:
		var squad: SquadData = _squads[squad_id]
		if squad.faction.to_lower() == wanted:
			result.append(squad)
	return result


func get_default_scenario() -> ScenarioData:
	if _scenario_order.is_empty():
		return null
	return _scenarios[_scenario_order[0]]


# ----------------------------------------------------------------
# Validation
# ----------------------------------------------------------------

func validate() -> Array[String]:
	var errors: Array[String] = []
	errors.append_array(load_errors)
	if schema_version != SCHEMA_VERSION:
		errors.append("schema_version must be %d (got %d)" % [SCHEMA_VERSION, schema_version])
	errors.append_array(_validate_global_ids())
	for weapon_id in _weapon_order:
		errors.append_array(validate_weapon(_weapons[weapon_id]))
	for ability_id in _ability_order:
		errors.append_array(validate_ability(_abilities[ability_id]))
	for unit_id in _unit_order:
		errors.append_array(validate_unit(_units[unit_id]))
	for card_id in _card_order:
		errors.append_array(validate_card(_cards[card_id]))
	for squad_id in _squad_order:
		errors.append_array(validate_squad(_squads[squad_id]))
	for scenario_id in _scenario_order:
		errors.append_array(validate_scenario(_scenarios[scenario_id]))
	return errors


func validate_unit(unit: UnitData) -> Array[String]:
	var errors: Array[String] = []
	if unit == null:
		errors.append("unit: null")
		return errors
	var label := "unit '%s'" % unit.id
	if unit.id.strip_edges().is_empty():
		errors.append("unit: empty id")
	if unit.display_name.strip_edges().is_empty():
		errors.append("%s: empty name" % label)
	if unit.faction.strip_edges().is_empty():
		errors.append("%s: empty faction" % label)
	if unit.max_hp < 1:
		errors.append("%s: max_hp must be >= 1" % label)
	if unit.victory_points < 0:
		errors.append("%s: victory_points must be >= 0" % label)
	if unit.timeline_start < TIMELINE_MIN or unit.timeline_start > TIMELINE_MAX:
		errors.append("%s: timeline_start must be in %d..%d" % [label, TIMELINE_MIN, TIMELINE_MAX])
	if unit.advance_distance < 1 or unit.advance_distance > 8:
		errors.append("%s: advance_distance must be in 1..8" % label)
	if unit.shields < 0:
		errors.append("%s: shields must be >= 0" % label)
	if unit.starting_energy < 0:
		errors.append("%s: starting_energy must be >= 0" % label)
	if unit.weapon_ids.is_empty():
		errors.append("%s: must reference at least one weapon" % label)
	var seen_weapons := {}
	for weapon_id in unit.weapon_ids:
		if weapon_id.strip_edges().is_empty():
			errors.append("%s: empty weapon id" % label)
		elif seen_weapons.has(weapon_id):
			errors.append("%s: duplicate weapon reference '%s'" % [label, weapon_id])
		elif not _weapons.has(weapon_id):
			errors.append("%s: unknown weapon '%s'" % [label, weapon_id])
		seen_weapons[weapon_id] = true
	var seen_abilities := {}
	for ability_id in unit.ability_ids:
		if ability_id.strip_edges().is_empty():
			errors.append("%s: empty ability id" % label)
		elif seen_abilities.has(ability_id):
			errors.append("%s: duplicate ability reference '%s'" % [label, ability_id])
		elif not _abilities.has(ability_id):
			errors.append("%s: unknown ability '%s'" % [label, ability_id])
		seen_abilities[ability_id] = true
	return errors


func validate_weapon(weapon: WeaponData) -> Array[String]:
	var errors: Array[String] = []
	if weapon == null:
		errors.append("weapon: null")
		return errors
	var label := "weapon '%s'" % weapon.id
	if weapon.id.strip_edges().is_empty():
		errors.append("weapon: empty id")
	if weapon.display_name.strip_edges().is_empty():
		errors.append("%s: empty name" % label)
	if weapon.kind != WeaponData.Kind.MELEE and weapon.kind != WeaponData.Kind.RANGED:
		errors.append("%s: invalid kind %d" % [label, int(weapon.kind)])
	if weapon.timeline_cost < 0:
		errors.append("%s: timeline_cost must be >= 0" % label)
	if weapon.attack_range < 1:
		errors.append("%s: range must be >= 1" % label)
	if weapon.strength < 1:
		errors.append("%s: strength must be >= 1" % label)
	if int(weapon.line_of_sight) < 0 or int(weapon.line_of_sight) > int(WeaponData.LineOfSight.IGNORED):
		errors.append("%s: invalid line_of_sight value" % label)
	if weapon.critical_damage_bonus < 0:
		errors.append("%s: critical_damage_bonus must be >= 0" % label)
	for tag in weapon.tags:
		if tag.strip_edges().is_empty():
			errors.append("%s: empty tag" % label)
	return errors


func validate_ability(ability: AbilityData) -> Array[String]:
	var errors: Array[String] = []
	if ability == null:
		errors.append("ability: null")
		return errors
	var label := "ability '%s'" % ability.id
	if ability.id.strip_edges().is_empty():
		errors.append("ability: empty id")
	if ability.display_name.strip_edges().is_empty():
		errors.append("%s: empty name" % label)
	if int(ability.kind) < 0 or int(ability.kind) > int(AbilityData.Kind.ENERGY):
		errors.append("%s: invalid kind %d" % [label, int(ability.kind)])
	if int(ability.trigger) < 0 or int(ability.trigger) > int(AbilityData.Trigger.ON_ACTIVATION_END):
		errors.append("%s: invalid trigger %d" % [label, int(ability.trigger)])
	if ability.is_response() and ability.trigger == AbilityData.Trigger.NONE:
		errors.append("%s: Response abilities require a trigger" % label)
	if not ability.is_response() and ability.trigger != AbilityData.Trigger.NONE:
		errors.append("%s: only Response abilities may declare a trigger" % label)
	if ability.timeline_cost < 0:
		errors.append("%s: timeline_cost must be >= 0" % label)
	if ability.energy_cost < 0:
		errors.append("%s: energy_cost must be >= 0" % label)
	if ability.effect_range < 0:
		errors.append("%s: range must be >= 0" % label)
	errors.append_array(_validate_effects(ability.effects, label))
	return errors


func validate_card(card: TacticsCardData) -> Array[String]:
	var errors: Array[String] = []
	if card == null:
		errors.append("card: null")
		return errors
	var label := "card '%s'" % card.id
	if card.id.strip_edges().is_empty():
		errors.append("card: empty id")
	if card.display_name.strip_edges().is_empty():
		errors.append("%s: empty name" % label)
	if int(card.kind) < 0 or int(card.kind) > int(TacticsCardData.Kind.RESPONSE):
		errors.append("%s: invalid kind %d" % [label, int(card.kind)])
	if int(card.trigger) < 0 or int(card.trigger) > int(TacticsCardData.Trigger.ON_ACTIVATION_END):
		errors.append("%s: invalid trigger %d" % [label, int(card.trigger)])
	if card.is_response() and card.trigger == TacticsCardData.Trigger.NONE:
		errors.append("%s: Response cards require a trigger" % label)
	if not card.is_response() and card.trigger != TacticsCardData.Trigger.NONE:
		errors.append("%s: only Response cards may declare a trigger" % label)
	if card.timeline_cost < 0:
		errors.append("%s: timeline_cost must be >= 0" % label)
	if card.effect_range < 0:
		errors.append("%s: range must be >= 0" % label)
	if not card.signature_tag.is_empty() and not _catalog_has_signature(card.signature_tag):
		errors.append("%s: signature tag '%s' does not match any unit" % [label, card.signature_tag])
	if not card.trait_requirement.is_empty() and not _catalog_has_trait(card.trait_requirement):
		errors.append("%s: trait requirement '%s' does not match any unit" % [label, card.trait_requirement])
	errors.append_array(_validate_effects(card.effects, label))
	return errors


func validate_squad(squad: SquadData) -> Array[String]:
	var errors: Array[String] = []
	if squad == null:
		errors.append("squad: null")
		return errors
	var label := "squad '%s'" % squad.id
	if squad.id.strip_edges().is_empty():
		errors.append("squad: empty id")
	if squad.display_name.strip_edges().is_empty():
		errors.append("%s: empty name" % label)
	if squad.faction.strip_edges().is_empty():
		errors.append("%s: empty faction" % label)
	if squad.unit_ids.size() != STANDARD_SQUAD_SIZE:
		errors.append("%s: must contain exactly %d units (got %d)" % [label, STANDARD_SQUAD_SIZE, squad.unit_ids.size()])
	var seen_units := {}
	for unit_id in squad.unit_ids:
		if unit_id.strip_edges().is_empty():
			errors.append("%s: empty unit id" % label)
		elif seen_units.has(unit_id):
			var duplicate := get_unit(unit_id)
			if duplicate == null or not duplicate.mass_produced:
				errors.append("%s: duplicate unit '%s' is only legal for Mass Produced units" % [label, unit_id])
		elif not _units.has(unit_id):
			errors.append("%s: unknown unit '%s'" % [label, unit_id])
		seen_units[unit_id] = true
	errors.append_array(validate_deck(squad.tactics_deck, squad))
	return errors


func validate_deck(card_ids: Array[String], squad: SquadData) -> Array[String]:
	var errors: Array[String] = []
	var label := "deck"
	if squad != null:
		label = "squad '%s' deck" % squad.id
	if card_ids.size() != STANDARD_DECK_SIZE:
		errors.append("%s: must contain exactly %d cards (got %d)" % [label, STANDARD_DECK_SIZE, card_ids.size()])
	var seen_cards := {}
	for card_id in card_ids:
		if card_id.strip_edges().is_empty():
			errors.append("%s: empty card id" % label)
		elif seen_cards.has(card_id):
			errors.append("%s: duplicate card '%s'" % [label, card_id])
		elif not _cards.has(card_id):
			errors.append("%s: unknown card '%s'" % [label, card_id])
		else:
			var card: TacticsCardData = _cards[card_id]
			if squad != null:
				if not card.signature_tag.is_empty() and not _squad_has_signature(squad, card.signature_tag):
					errors.append("%s: card '%s' requires signature tag '%s'" % [label, card_id, card.signature_tag])
				if not card.trait_requirement.is_empty() and not _squad_has_trait(squad, card.trait_requirement):
					errors.append("%s: card '%s' requires trait '%s'" % [label, card_id, card.trait_requirement])
		seen_cards[card_id] = true
	return errors


func validate_scenario(scenario: ScenarioData) -> Array[String]:
	var errors: Array[String] = []
	if scenario == null:
		errors.append("scenario: null")
		return errors
	var label := "scenario '%s'" % scenario.id
	if scenario.id.strip_edges().is_empty():
		errors.append("scenario: empty id")
	if scenario.display_name.strip_edges().is_empty():
		errors.append("%s: empty name" % label)
	if scenario.player_count != 2:
		errors.append("%s: player_count must be 2" % label)
	if scenario.units_per_player < 1 or scenario.units_per_player > 5:
		errors.append("%s: units_per_player must be in 1..5" % label)
	if scenario.phases < 1:
		errors.append("%s: phases must be >= 1" % label)
	if scenario.rounds_per_phase != 10:
		errors.append("%s: rounds_per_phase must be 10" % label)
	if scenario.objectives.is_empty():
		errors.append("%s: must define at least one objective" % label)
	var seen_objectives := {}
	for i in scenario.objectives.size():
		var objective: Dictionary = scenario.objectives[i]
		var objective_id := str(objective.get("id", ""))
		var prefix := "%s objective[%d]" % [label, i]
		if objective_id.strip_edges().is_empty():
			errors.append("%s: empty id" % prefix)
		elif seen_objectives.has(objective_id):
			errors.append("%s: duplicate objective id '%s'" % [prefix, objective_id])
		seen_objectives[objective_id] = true
		if str(objective.get("name", "")).strip_edges().is_empty():
			errors.append("%s: empty name" % prefix)
		if not objective.has("vp_per_phase"):
			errors.append("%s: missing vp_per_phase" % prefix)
		elif int(objective.get("vp_per_phase", -1)) < 0:
			errors.append("%s: vp_per_phase must be >= 0" % prefix)
	return errors


func validate_squad_for_scenario(squad_id: String, scenario_id: String) -> Array[String]:
	var errors: Array[String] = []
	var squad := get_squad(squad_id)
	var scenario := get_scenario(scenario_id)
	if squad == null:
		errors.append("squad '%s' not found" % squad_id)
	if scenario == null:
		errors.append("scenario '%s' not found" % scenario_id)
	if squad == null or scenario == null:
		return errors
	errors.append_array(validate_squad(squad))
	if squad.unit_ids.size() != scenario.units_per_player:
		errors.append("squad '%s': scenario requires %d units (got %d)" % [squad_id, scenario.units_per_player, squad.unit_ids.size()])
	if scenario.require_single_faction:
		var faction := ""
		for unit_id in squad.unit_ids:
			var unit := get_unit(unit_id)
			if unit == null:
				continue
			if faction.is_empty():
				faction = unit.faction
			elif unit.faction != faction:
				errors.append("squad '%s': scenario requires a single faction" % squad_id)
				break
	return errors


# ----------------------------------------------------------------
# Internal loading
# ----------------------------------------------------------------

func _reset() -> void:
	schema_version = 0
	load_errors = []
	_errors = []
	_units = {}
	_weapons = {}
	_abilities = {}
	_cards = {}
	_squads = {}
	_scenarios = {}
	_unit_order = []
	_weapon_order = []
	_ability_order = []
	_card_order = []
	_squad_order = []
	_scenario_order = []


func _parse_text(text: String, source: String) -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(text)
	if parse_error != OK:
		_error("JSON parse error in %s (line %d): %s" % [source, parser.get_error_line(), parser.get_error_message()])
		return
	var root: Variant = parser.data
	if typeof(root) != TYPE_DICTIONARY:
		_error("Catalog root in %s must be a JSON object" % source)
		return
	var data: Dictionary = root
	schema_version = int(data.get("schema_version", 0))
	if schema_version != SCHEMA_VERSION:
		_error("Unsupported schema_version %d in %s (expected %d)" % [schema_version, source, SCHEMA_VERSION])
	_build_weapons(_raw_array(data.get("weapons", []), "weapons"))
	_build_abilities(_raw_array(data.get("abilities", []), "abilities"))
	_build_units(_raw_array(data.get("units", []), "units"))
	_build_cards(_raw_array(data.get("tactics_cards", []), "tactics_cards"))
	_build_squads(_raw_array(data.get("squads", []), "squads"))
	_build_scenarios(_raw_array(data.get("scenarios", []), "scenarios"))


func _build_weapons(raw: Array) -> void:
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			_error("weapons: each entry must be an object")
			continue
		var entry: Dictionary = item
		var weapon := WeaponData.new()
		weapon.id = str(entry.get("id", ""))
		weapon.display_name = str(entry.get("name", ""))
		weapon.kind = _map_weapon_kind(entry.get("kind", "ranged"), weapon.id)
		weapon.timeline_cost = int(entry.get("timeline_cost", 1))
		weapon.attack_range = int(entry.get("range", 1))
		weapon.strength = int(entry.get("strength", 1))
		weapon.line_of_sight = _map_line_of_sight(entry.get("line_of_sight", "default"), weapon.id)
		weapon.critical_damage_bonus = int(entry.get("critical_damage_bonus", 0))
		weapon.critical_effect = str(entry.get("critical_effect", ""))
		weapon.effect = str(entry.get("effect", ""))
		weapon.area_pattern = str(entry.get("area_pattern", ""))
		weapon.tags = _to_string_array(entry.get("tags", []))
		if not _register_id(_weapons, _weapon_order, weapon.id, "weapon"):
			continue
		_weapons[weapon.id] = weapon


func _build_abilities(raw: Array) -> void:
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			_error("abilities: each entry must be an object")
			continue
		var entry: Dictionary = item
		var ability := AbilityData.new()
		ability.id = str(entry.get("id", ""))
		ability.display_name = str(entry.get("name", ""))
		ability.kind = _map_ability_kind(entry.get("kind", "command"), ability.id)
		ability.trigger = _map_trigger(entry.get("trigger", "none"), ability.id)
		ability.timeline_cost = int(entry.get("timeline_cost", 0))
		ability.energy_cost = int(entry.get("energy_cost", 0))
		ability.effect_range = int(entry.get("range", 0))
		ability.requires_line_of_sight = bool(entry.get("requires_line_of_sight", true))
		ability.signature_tag = str(entry.get("signature_tag", ""))
		ability.trait_requirement = str(entry.get("trait_requirement", ""))
		ability.description = str(entry.get("description", ""))
		ability.effects = _to_effect_array(entry.get("effects", []))
		if not _register_id(_abilities, _ability_order, ability.id, "ability"):
			continue
		_abilities[ability.id] = ability


func _build_units(raw: Array) -> void:
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			_error("units: each entry must be an object")
			continue
		var entry: Dictionary = item
		var unit := UnitData.new()
		unit.id = str(entry.get("id", ""))
		unit.display_name = str(entry.get("name", ""))
		unit.faction = str(entry.get("faction", "")).to_lower()
		unit.traits = _to_string_array(entry.get("traits", []))
		unit.signature_tag = str(entry.get("signature_tag", ""))
		unit.max_hp = int(entry.get("max_hp", 1))
		unit.victory_points = int(entry.get("victory_points", 0))
		unit.timeline_start = int(entry.get("timeline_start", 1))
		unit.advance_distance = int(entry.get("advance_distance", 3))
		unit.shields = int(entry.get("shields", 0))
		unit.starting_energy = int(entry.get("starting_energy", 0))
		unit.mass_produced = bool(entry.get("mass_produced", false))
		unit.weapon_ids = _to_string_array(entry.get("weapon_ids", []))
		unit.ability_ids = _to_string_array(entry.get("ability_ids", []))
		if not _register_id(_units, _unit_order, unit.id, "unit"):
			continue
		_units[unit.id] = unit


func _build_cards(raw: Array) -> void:
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			_error("tactics_cards: each entry must be an object")
			continue
		var entry: Dictionary = item
		var card := TacticsCardData.new()
		card.id = str(entry.get("id", ""))
		card.display_name = str(entry.get("name", ""))
		card.kind = _map_card_kind(entry.get("kind", "command"), card.id)
		card.trigger = _map_trigger(entry.get("trigger", "none"), card.id)
		card.timeline_cost = int(entry.get("timeline_cost", 0))
		card.effect_range = int(entry.get("range", 0))
		card.requires_line_of_sight = bool(entry.get("requires_line_of_sight", false))
		card.signature_tag = str(entry.get("signature_tag", ""))
		card.trait_requirement = str(entry.get("trait_requirement", ""))
		card.description = str(entry.get("description", ""))
		card.effects = _to_effect_array(entry.get("effects", []))
		if not _register_id(_cards, _card_order, card.id, "card"):
			continue
		_cards[card.id] = card


func _build_squads(raw: Array) -> void:
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			_error("squads: each entry must be an object")
			continue
		var entry: Dictionary = item
		var squad := SquadData.new()
		squad.id = str(entry.get("id", ""))
		squad.display_name = str(entry.get("name", ""))
		squad.faction = str(entry.get("faction", "")).to_lower()
		squad.unit_ids = _to_string_array(entry.get("unit_ids", []))
		squad.tactics_deck = _to_string_array(entry.get("tactics_deck", []))
		if not _register_id(_squads, _squad_order, squad.id, "squad"):
			continue
		_squads[squad.id] = squad


func _build_scenarios(raw: Array) -> void:
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			_error("scenarios: each entry must be an object")
			continue
		var entry: Dictionary = item
		var scenario := ScenarioData.new()
		scenario.id = str(entry.get("id", ""))
		scenario.display_name = str(entry.get("name", ""))
		scenario.description = str(entry.get("description", ""))
		scenario.player_count = int(entry.get("player_count", 2))
		scenario.units_per_player = int(entry.get("units_per_player", 3))
		scenario.phases = int(entry.get("phases", 2))
		scenario.rounds_per_phase = int(entry.get("rounds_per_phase", 10))
		scenario.require_single_faction = bool(entry.get("require_single_faction", false))
		scenario.objectives = _to_dictionary_array(entry.get("objectives", []))
		if not _register_id(_scenarios, _scenario_order, scenario.id, "scenario"):
			continue
		_scenarios[scenario.id] = scenario


func _register_id(target: Dictionary, order: Array[String], id_value: String, section: String) -> bool:
	if id_value.strip_edges().is_empty():
		_error("%s: empty id" % section)
		return false
	if target.has(id_value):
		_error("%s: duplicate id '%s'" % [section, id_value])
		return false
	order.append(id_value)
	return true


func _error(message: String) -> void:
	_errors.append(message)


func _raw_array(value: Variant, section: String) -> Array:
	if typeof(value) != TYPE_ARRAY:
		_error("%s must be an array" % section)
		return []
	return value


func _to_string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		result.append(str(item))
	return result


func _to_effect_array(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		if typeof(item) == TYPE_DICTIONARY:
			result.append(item.duplicate(true))
	return result


func _to_dictionary_array(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(value) != TYPE_ARRAY:
		return result
	for item in value:
		if typeof(item) == TYPE_DICTIONARY:
			result.append(item.duplicate(true))
	return result


func _map_weapon_kind(value: Variant, context: String) -> int:
	match str(value).to_lower():
		"melee":
			return WeaponData.Kind.MELEE
		"ranged":
			return WeaponData.Kind.RANGED
		_:
			_error("weapon '%s': unknown kind '%s'" % [context, str(value)])
			return WeaponData.Kind.RANGED


func _map_line_of_sight(value: Variant, context: String) -> int:
	match str(value).to_lower():
		"default":
			return WeaponData.LineOfSight.DEFAULT
		"required":
			return WeaponData.LineOfSight.REQUIRED
		"ignored":
			return WeaponData.LineOfSight.IGNORED
		_:
			_error("weapon '%s': unknown line_of_sight '%s'" % [context, str(value)])
			return WeaponData.LineOfSight.DEFAULT


func _map_ability_kind(value: Variant, context: String) -> int:
	match str(value).to_lower():
		"command":
			return AbilityData.Kind.COMMAND
		"response":
			return AbilityData.Kind.RESPONSE
		"attack":
			return AbilityData.Kind.ATTACK
		"ongoing":
			return AbilityData.Kind.ONGOING
		"setup":
			return AbilityData.Kind.SETUP
		"energy":
			return AbilityData.Kind.ENERGY
		_:
			_error("ability '%s': unknown kind '%s'" % [context, str(value)])
			return AbilityData.Kind.COMMAND


func _map_card_kind(value: Variant, context: String) -> int:
	match str(value).to_lower():
		"attack":
			return TacticsCardData.Kind.ATTACK
		"command":
			return TacticsCardData.Kind.COMMAND
		"response":
			return TacticsCardData.Kind.RESPONSE
		_:
			_error("card '%s': unknown kind '%s'" % [context, str(value)])
			return TacticsCardData.Kind.COMMAND


func _map_trigger(value: Variant, context: String) -> int:
	match str(value).to_lower():
		"none":
			return 0
		"before_attack_roll":
			return 1
		"after_attack_roll":
			return 2
		"after_combat_damage":
			return 3
		"on_defeat":
			return 4
		"on_deploy":
			return 5
		"on_activation_start":
			return 6
		"on_activation_end":
			return 7
		_:
			_error("'%s': unknown trigger '%s'" % [context, str(value)])
			return 0


# ----------------------------------------------------------------
# Internal validation helpers
# ----------------------------------------------------------------

func _validate_global_ids() -> Array[String]:
	var errors: Array[String] = []
	var seen := {}
	for id_value in _all_ids():
		if seen.has(id_value):
			errors.append("duplicate global id '%s'" % id_value)
		seen[id_value] = true
	return errors


func _all_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.append_array(_unit_order)
	ids.append_array(_weapon_order)
	ids.append_array(_ability_order)
	ids.append_array(_card_order)
	ids.append_array(_squad_order)
	ids.append_array(_scenario_order)
	return ids


func _validate_effects(effects: Array[Dictionary], label: String) -> Array[String]:
	var errors: Array[String] = []
	for i in effects.size():
		var effect: Dictionary = effects[i]
		var prefix := "%s effect[%d]" % [label, i]
		var op := str(effect.get("op", "")).to_lower()
		if op.is_empty():
			errors.append("%s: missing 'op'" % prefix)
			continue
		if not EFFECT_OPS.has(op):
			errors.append("%s: unknown op '%s'" % [prefix, op])
			continue
		match op:
			"stat_modifier":
				_check_enum(effect, "stat", STAT_NAMES, prefix, errors)
				_check_enum(effect, "duration", DURATIONS, prefix, errors)
				_check_enum(effect, "target", TARGETS, prefix, errors)
				_check_int(effect, "amount", prefix, errors)
			"damage_modifier":
				_check_enum(effect, "target", TARGETS, prefix, errors)
				_check_int(effect, "amount", prefix, errors)
			"heal":
				_check_enum(effect, "target", TARGETS, prefix, errors)
				_check_positive_int(effect, "amount", prefix, errors)
			"move":
				_check_enum(effect, "target", TARGETS, prefix, errors)
				_check_positive_int(effect, "distance", prefix, errors)
				_check_enum(effect, "kind", MOVE_KINDS, prefix, errors)
			"apply_status":
				_check_enum(effect, "target", TARGETS, prefix, errors)
				_check_enum(effect, "status", STATUSES, prefix, errors)
			"gain_resource":
				_check_enum(effect, "target", TARGETS, prefix, errors)
				_check_enum(effect, "resource", RESOURCES, prefix, errors)
				_check_positive_int(effect, "amount", prefix, errors)
			"attack":
				_check_string(effect, "weapon_id", prefix, errors)
				_check_int(effect, "timeline_cost", prefix, errors)
			"draw_cards":
				_check_positive_int(effect, "amount", prefix, errors)
	return errors


func _check_enum(effect: Dictionary, key: String, allowed: Array, prefix: String, errors: Array[String]) -> void:
	if not effect.has(key):
		errors.append("%s: missing '%s'" % [prefix, key])
		return
	var value := str(effect.get(key, "")).to_lower()
	if not allowed.has(value):
		errors.append("%s: '%s' must be one of %s (got '%s')" % [prefix, key, str(allowed), value])


func _check_int(effect: Dictionary, key: String, prefix: String, errors: Array[String]) -> void:
	if not effect.has(key):
		errors.append("%s: missing '%s'" % [prefix, key])
		return
	var value: Variant = effect.get(key)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		errors.append("%s: '%s' must be a number" % [prefix, key])


func _check_positive_int(effect: Dictionary, key: String, prefix: String, errors: Array[String]) -> void:
	if not effect.has(key):
		errors.append("%s: missing '%s'" % [prefix, key])
		return
	var value: Variant = effect.get(key)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		errors.append("%s: '%s' must be a number" % [prefix, key])
	elif int(value) <= 0:
		errors.append("%s: '%s' must be > 0" % [prefix, key])


func _check_string(effect: Dictionary, key: String, prefix: String, errors: Array[String]) -> void:
	if not effect.has(key) or str(effect.get(key, "")).strip_edges().is_empty():
		errors.append("%s: missing non-empty '%s'" % [prefix, key])


func _catalog_has_signature(tag: String) -> bool:
	for unit_id in _unit_order:
		var unit: UnitData = _units[unit_id]
		if unit.signature_tag == tag:
			return true
	return false


func _catalog_has_trait(trait_name: String) -> bool:
	for unit_id in _unit_order:
		var unit: UnitData = _units[unit_id]
		if unit.traits.has(trait_name):
			return true
	return false


func _squad_has_signature(squad: SquadData, tag: String) -> bool:
	for unit_id in squad.unit_ids:
		var unit := get_unit(unit_id)
		if unit != null and unit.signature_tag == tag:
			return true
	return false


func _squad_has_trait(squad: SquadData, trait_name: String) -> bool:
	for unit_id in squad.unit_ids:
		var unit := get_unit(unit_id)
		if unit != null and unit.traits.has(trait_name):
			return true
	return false
