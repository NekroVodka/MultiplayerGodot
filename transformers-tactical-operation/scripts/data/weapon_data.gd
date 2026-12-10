class_name WeaponData
extends Resource

## Weapon card data.
##
## Gundam Assemble rules represented here:
## - Strength is the number of d10 attack dice, not direct damage.
## - Range 1 means an adjacent target (no Line of Sight check).
## - Range 2+ requires Line of Sight unless the weapon says otherwise.
## - Timeline cost is paid immediately when the attack is declared.
## - A critical hit effect triggers once per attack unless stated otherwise.

enum Kind { MELEE, RANGED }
enum LineOfSight { DEFAULT, REQUIRED, IGNORED }

@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.RANGED
@export var timeline_cost: int = 1
@export var attack_range: int = 1
@export var strength: int = 1
@export var line_of_sight: LineOfSight = LineOfSight.DEFAULT
@export var critical_damage_bonus: int = 0
@export var critical_effect: String = ""
@export var effect: String = ""
@export var area_pattern: String = ""
@export var tags: Array[String] = []


func requires_line_of_sight() -> bool:
	match line_of_sight:
		LineOfSight.REQUIRED:
			return true
		LineOfSight.IGNORED:
			return false
		_:
			return attack_range >= 2


func is_melee() -> bool:
	return kind == Kind.MELEE
