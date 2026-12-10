class_name SquadData
extends Resource

## A closed squad plus its 9-card tactics deck.
##
## The standard project squad is three units. Gundam Assemble allows mixed
## factions unless a scenario says otherwise; scenarios can require a single
## faction through ScenarioData.require_single_faction.

@export var id: String = ""
@export var display_name: String = ""
@export var faction: String = ""
@export var unit_ids: Array[String] = []
@export var tactics_deck: Array[String] = []


func contains_unit(unit_id: String) -> bool:
	return unit_ids.has(unit_id)


func contains_card(card_id: String) -> bool:
	return tactics_deck.has(card_id)
