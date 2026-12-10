class_name TestValidators
extends TestCase

## Tests for GameCatalog validation rules (duplicate ids, bad ranges, broken references).

var catalog: GameCatalog = GameCatalog.load_default()


func test_validate_clean_catalog() -> void:
	var errors := catalog.validate()
	assert_eq(errors.size(), 0, "expected clean catalog, got %d errors: %s" % [errors.size(), str(errors)])


func test_validate_duplicate_unit_id() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [],
	  "units": [
	    { "id": "unit_dup", "name": "Dup", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": ["w1"], "ability_ids": [] },
	    { "id": "unit_dup", "name": "Dup2", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": [], "ability_ids": [] }
	  ],
	  "tactics_cards": [],
	  "squads": [],
	  "scenarios": []
	}
	"""
	var errors := catalog.load_from_string(json)
	assert_eq(errors.size(), 0, "load should succeed, got: %s" % str(errors))
	errors = catalog.validate()
	assert_gt(errors.size(), 0, "expected duplicate id error")
	var found := false
	for error in errors:
		if error.find("duplicate id") != -1:
			found = true
			break
	assert_true(found, "expected a 'duplicate id' validation error")


func test_validate_unknown_weapon_reference() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [],
	  "units": [
	    { "id": "unit_1", "name": "U", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": ["weapon_missing"], "ability_ids": [] }
	  ],
	  "tactics_cards": [],
	  "squads": [],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected unknown weapon reference error")
	var found := false
	for error in errors:
		if error.find("unknown weapon") != -1:
			found = true
			break
	assert_true(found, "expected an 'unknown weapon' validation error")


func test_validate_squad_wrong_size() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [],
	  "units": [
	    { "id": "u1", "name": "U1", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": [], "ability_ids": [] },
	    { "id": "u2", "name": "U2", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": [], "ability_ids": [] }
	  ],
	  "tactics_cards": [],
	  "squads": [
	    { "id": "s1", "name": "S1", "faction": "autobot", "unit_ids": ["u1"], "tactics_deck": [] }
	  ],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected squad size validation error")
	var found := false
	for error in errors:
		if error.find("must contain exactly") != -1:
			found = true
			break
	assert_true(found, "expected a 'must contain exactly' squad error")


func test_validate_deck_wrong_size() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [],
	  "units": [
	    { "id": "u1", "name": "U1", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": [], "ability_ids": [] }
	  ],
	  "tactics_cards": [],
	  "squads": [
	    { "id": "s1", "name": "S1", "faction": "autobot", "unit_ids": ["u1", "u1", "u1"], "tactics_deck": ["c1", "c2"] }
	  ],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected deck size validation error")
	var found := false
	for error in errors:
		if error.find("must contain exactly 9 cards") != -1:
			found = true
			break
	assert_true(found, "expected a 'must contain exactly 9 cards' error")


func test_validate_card_unknown_signature_tag() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [],
	  "units": [
	    { "id": "u1", "name": "U1", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": [], "ability_ids": [], "signature_tag": "" }
	  ],
	  "tactics_cards": [
	    { "id": "c1", "name": "C1", "kind": "command", "trigger": "none", "signature_tag": "Nonexistent Tag", "trait_requirement": "", "timeline_cost": 0, "effects": [] }
	  ],
	  "squads": [
	    { "id": "s1", "name": "S1", "faction": "autobot", "unit_ids": ["u1", "u1", "u1"], "tactics_deck": ["c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9"] }
	  ],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected unknown signature tag error")
	var found := false
	for error in errors:
		if error.find("signature tag") != -1:
			found = true
			break
	assert_true(found, "expected a 'signature tag' validation error")


func test_validate_unit_timeline_out_of_range() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [
	    { "id": "w1", "name": "W1", "kind": "ranged", "timeline_cost": 1, "range": 2, "strength": 2, "line_of_sight": "default" }
	  ],
	  "abilities": [],
	  "units": [
	    { "id": "u1", "name": "U1", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 11, "advance_distance": 3, "weapon_ids": ["w1"], "ability_ids": [] }
	  ],
	  "tactics_cards": [],
	  "squads": [],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected timeline_start out of range error")
	var found := false
	for error in errors:
		if error.find("timeline_start") != -1:
			found = true
			break
	assert_true(found, "expected a 'timeline_start' range error")


func test_validate_weapon_strength_zero() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [
	    { "id": "w1", "name": "W1", "kind": "ranged", "timeline_cost": 1, "range": 2, "strength": 0, "line_of_sight": "default" }
	  ],
	  "abilities": [],
	  "units": [],
	  "tactics_cards": [],
	  "squads": [],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected strength zero error")
	var found := false
	for error in errors:
		if error.find("strength must be >= 1") != -1:
			found = true
			break
	assert_true(found, "expected a 'strength must be >= 1' error")


func test_validate_effect_unknown_op() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [
	    { "id": "a1", "name": "A1", "kind": "command", "trigger": "none", "timeline_cost": 0, "energy_cost": 0, "range": 0, "requires_line_of_sight": false, "signature_tag": "", "trait_requirement": "", "description": "", "effects": [ { "op": "teleport_to_mars", "amount": 1 } ] }
	  ],
	  "units": [],
	  "tactics_cards": [],
	  "squads": [],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected unknown op error")
	var found := false
	for error in errors:
		if error.find("unknown op") != -1:
			found = true
			break
	assert_true(found, "expected an 'unknown op' validation error")


func test_validate_response_without_trigger() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [
	    { "id": "a1", "name": "A1", "kind": "response", "trigger": "none", "timeline_cost": 0, "energy_cost": 0, "range": 0, "requires_line_of_sight": false, "signature_tag": "", "trait_requirement": "", "description": "", "effects": [] }
	  ],
	  "units": [],
	  "tactics_cards": [],
	  "squads": [],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected response without trigger error")
	var found := false
	for error in errors:
		if error.find("Response abilities require a trigger") != -1:
			found = true
			break
	assert_true(found, "expected a 'Response abilities require a trigger' error")


func test_validate_card_duplicate_in_deck() -> void:
	var json := """
	{
	  "schema_version": 1,
	  "weapons": [],
	  "abilities": [],
	  "units": [
	    { "id": "u1", "name": "U1", "faction": "autobot", "max_hp": 4, "victory_points": 2, "timeline_start": 2, "advance_distance": 3, "weapon_ids": [], "ability_ids": [] }
	  ],
	  "tactics_cards": [
	    { "id": "c1", "name": "C1", "kind": "command", "trigger": "none", "signature_tag": "", "trait_requirement": "", "timeline_cost": 0, "effects": [] }
	  ],
	  "squads": [
	    { "id": "s1", "name": "S1", "faction": "autobot", "unit_ids": ["u1", "u1", "u1"], "tactics_deck": ["c1", "c1", "c1", "c1", "c1", "c1", "c1", "c1", "c1"] }
	  ],
	  "scenarios": []
	}
	"""
	catalog.load_from_string(json)
	var errors := catalog.validate()
	assert_gt(errors.size(), 0, "expected duplicate card in deck error")
	var found := false
	for error in errors:
		if error.find("duplicate card") != -1:
			found = true
			break
	assert_true(found, "expected a 'duplicate card' error")
