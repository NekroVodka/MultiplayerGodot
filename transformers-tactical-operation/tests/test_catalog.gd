class_name TestCatalog
extends TestCase

## Tests for GameCatalog: loading, typing, accessors, and validation.

var catalog: GameCatalog = GameCatalog.load_default()


func test_loads_default_catalog() -> void:
	var errors := catalog.load_from_file("res://data/catalog.json")
	assert_eq(errors.size(), 0, "expected no load errors, got %d" % errors.size())
	for error in errors:
		print("LOAD ERROR: %s" % error)


func test_schema_version() -> void:
	assert_eq(catalog.schema_version, 1)


func test_units_count() -> void:
	var units := catalog.get_units()
	assert_gte(units.size(), 1, "expected at least 1 unit, got %d" % units.size())


func test_all_ids_unique() -> void:
	var ids := []
	ids.append_array(catalog._unit_order)
	ids.append_array(catalog._weapon_order)
	ids.append_array(catalog._ability_order)
	ids.append_array(catalog._card_order)
	ids.append_array(catalog._squad_order)
	ids.append_array(catalog._scenario_order)
	var seen := {}
	var duplicate := ""
	for id_value in ids:
		if seen.has(id_value):
			duplicate = id_value
			break
		seen[id_value] = true
	assert_true(duplicate.is_empty(), "duplicate global id found: %s" % duplicate)


func test_unit_accessor() -> void:
	var unit := catalog.get_unit("unit_a_scout_01")
	assert_not_null(unit)
	assert_eq(unit.display_name, "Explorador A-1")
	assert_eq(unit.faction, "autobot")
	assert_eq(unit.max_hp, 4)
	assert_eq(unit.timeline_start, 2)
	assert_eq(unit.advance_distance, 4)
	assert_eq(unit.weapon_ids.size(), 2)
	assert_eq(unit.ability_ids.size(), 1)


func test_unknown_unit_returns_null() -> void:
	assert_null(catalog.get_unit("unit_does_not_exist"))


func test_weapon_accessor() -> void:
	var weapon := catalog.get_weapon("weapon_plasma_cannon")
	assert_not_null(weapon)
	assert_eq(weapon.display_name, "Cañon de Plasma")
	assert_eq(weapon.kind, WeaponData.Kind.RANGED)
	assert_eq(weapon.attack_range, 4)
	assert_eq(weapon.strength, 4)
	assert_eq(weapon.timeline_cost, 3)


func test_ability_accessor() -> void:
	var ability := catalog.get_ability("ability_heavy_armor")
	assert_not_null(ability)
	assert_eq(ability.display_name, "Heavy Armor")
	assert_eq(ability.kind, AbilityData.Kind.COMMAND)
	assert_eq(ability.trigger, AbilityData.Trigger.NONE)


func test_card_accessor() -> void:
	var card := catalog.get_card("card_strikethrough")
	assert_not_null(card)
	assert_eq(card.display_name, "Strikethrough")
	assert_eq(card.kind, TacticsCardData.Kind.RESPONSE)
	assert_eq(card.trigger, TacticsCardData.Trigger.AFTER_ATTACK_ROLL)


func test_squad_accessor() -> void:
	var squad := catalog.get_squad("squad_a_scouts")
	assert_not_null(squad)
	assert_eq(squad.unit_ids.size(), 3)
	assert_in("unit_a_scout_01", squad.unit_ids)


func test_scenario_accessor() -> void:
	var scenario := catalog.get_scenario("scenario_01")
	assert_not_null(scenario)
	assert_eq(scenario.units_per_player, 3)
	assert_eq(scenario.phases, 2)
	assert_eq(scenario.rounds_per_phase, 10)
	assert_eq(scenario.objectives.size(), 2)


func test_get_units_by_faction() -> void:
	var autobots := catalog.get_units_by_faction("autobot")
	var decepticons := catalog.get_units_by_faction("decepticon")
	assert_gte(autobots.size(), 1)
	assert_gte(decepticons.size(), 1)
	for unit in autobots:
		assert_eq(unit.faction, "autobot")
	for unit in decepticons:
		assert_eq(unit.faction, "decepticon")


func test_get_squads_by_faction() -> void:
	var squads := catalog.get_squads_by_faction("autobot")
	assert_gte(squads.size(), 1)
	for squad in squads:
		assert_eq(squad.faction, "autobot")


func test_default_scenario() -> void:
	var scenario := catalog.get_default_scenario()
	assert_not_null(scenario)
	assert_eq(scenario.id, "scenario_01")


func test_all_units_have_valid_ranges() -> void:
	for unit_id in catalog._unit_order:
		var unit := catalog.get_unit(unit_id)
		assert_range(unit.max_hp, 1, 50, unit.id + " max_hp")
		assert_range(unit.victory_points, 0, 10, unit.id + " vp")
		assert_range(unit.timeline_start, 1, 10, unit.id + " timeline_start")
		assert_range(unit.advance_distance, 1, 8, unit.id + " advance_distance")
		assert_range(unit.shields, 0, 5, unit.id + " shields")
		assert_false(unit.weapon_ids.is_empty(), unit.id + " must have at least one weapon")


func test_all_weapons_have_valid_ranges() -> void:
	for weapon_id in catalog._weapon_order:
		var weapon := catalog.get_weapon(weapon_id)
		assert_gte(weapon.timeline_cost, 0, weapon.id + " timeline_cost")
		assert_gte(weapon.attack_range, 1, weapon.id + " range")
		assert_gte(weapon.strength, 1, weapon.id + " strength")
		assert_true(weapon.kind == WeaponData.Kind.MELEE or weapon.kind == WeaponData.Kind.RANGED, weapon.id + " kind")


func test_validation_passes() -> void:
	var errors := catalog.validate()
	assert_eq(errors.size(), 0, "expected no validation errors, got %d: %s" % [errors.size(), str(errors)])
