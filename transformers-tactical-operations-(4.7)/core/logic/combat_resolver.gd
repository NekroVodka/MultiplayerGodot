# CombatResolver.gd
# Resolución de combate y daño para Transformers Tactical Skirmish.
#
# Implementa las reglas reales de Gundam Assemble:
#   - Dados d10: 1 siempre fallo, 4+ impacto, 9-10 crítico
#   - Accuracy modifica tiradas ordinarias (no convierte 1 ni normal en crítico)
#   - Cada impacto = 1 daño
#   - Escudos previenen 1 daño cada uno (aplicado tras otros modificadores)
#   - Efectos críticos aplican incluso si escudos absorben todo el daño
#   - Derrota: HP a 0, rival gana VP, vuelve a reserva, HP se resetea al máximo,
#     Timeline avanza 2 espacios (penalidad), se pierden estados, se conserva Energy/Upgrades
#
# Esta clase NO hereda de Node y no depende del render 3D.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name CombatResolver
extends RefCounted

# ----------------------------------------------------------------
# Resultado de un ataque
# ----------------------------------------------------------------

var attack_result_template: Dictionary = {
	"attacker_id": "",
	"target_id": "",
	"weapon_name": "",
	"dice_rolled": 0,
	"dice_results": [],           # Array de int (resultados de cada dado d10)
	"hits": 0,
	"criticals": 0,
	"damage_dealt": 0,
	"damage_prevented_by_shield": 0,
	"target_hp_after": 0,
	"target_defeated": false,
	"victory_points_gained": 0,
	"critical_effect": "",
	"accuracy_modifier": 0,
	"reason": ""
}

# ----------------------------------------------------------------
# Resolución completa de ataque
# ----------------------------------------------------------------

# Resuelve un ataque completo desde la declaración hasta el daño.
# Parámetros:
#   attacker_id: ID de la unidad atacante
#   target_id: ID de la unidad objetivo
#   weapon: diccionario con tl_cost, range, strength, effect_normal, effect_critical
#   accuracy_modifier: modificador de Accuracy (por elevación, etc.)
#   game_state: instancia de GameState para obtener HP, shields, etc.
#   rng: RandomNumberGenerator opcional para pruebas deterministas (seed).
#   strength_bonus: bonus de Strength de cartas tácticas (opcional, default 0)
#   damage_bonus: bonus de daño directo de cartas tácticas (opcional, default 0)
#
# Retorna un diccionario con el resultado completo del ataque.
func resolve_attack(
	attacker_id: String,
	target_id: String,
	weapon: Dictionary,
	accuracy_modifier: int,
	game_state: GameState,
	rng: RandomNumberGenerator = null,
	strength_bonus: int = 0,
	damage_bonus: int = 0
) -> Dictionary:
	var result := attack_result_template.duplicate()
	result["attacker_id"] = attacker_id
	result["target_id"] = target_id
	result["weapon_name"] = weapon["name"] if weapon.has("name") else "Arma desconocida"

	var attacker := game_state.get_unit(attacker_id)
	var target := game_state.get_unit(target_id)

	if attacker == {} or target == {}:
		result["reason"] = "Atacante o objetivo no encontrado"
		return result

	var strength := weapon["strength"] if weapon.has("strength") else 1
	var tl_cost := weapon["tl_cost"] if weapon.has("tl_cost") else 0

	# Aplicar bonus de Strength de cartas tácticas
	strength += strength_bonus

	# 2. Pagar coste TL (ya debería haberse pagado antes de llamar esta función,
	#    pero lo registramos aquí para el historial)
	result["dice_rolled"] = strength

	# 3. Lanzar dados de ataque (d10)
	var dice_results := []
	var hits := 0
	var criticals := 0

	for i in range(strength):
		var roll := rng.randi_range(1, 10) if rng != null else randi_range(1, 10)
		dice_results.append(roll)

		# 1 es siempre fallo
		if roll == 1:
			continue
		# 9 o 10 es crítico (siempre impacto)
		if roll >= 9:
			criticals += 1
			hits += 1
			continue
		# 4+ es impacto por defecto, modificado por Accuracy
		var modified_roll := roll + accuracy_modifier
		# Accuracy no convierte 1 en impacto (ya excluido arriba) ni normal en crítico
		if modified_roll >= 4:
			hits += 1

	result["dice_results"] = dice_results
	result["hits"] = hits
	result["criticals"] = criticals

	# 4. Calcular daño: cada impacto = 1 daño + bonus de daño de cartas
	var raw_damage := hits + damage_bonus

	# 5. Aplicar escudos (previenen 1 daño cada uno, tras otros modificadores)
	var target_shield := target["shield"] if target.has("shield") else 0
	var damage_prevented := min(target_shield, raw_damage)
	var damage_to_hp := raw_damage - damage_prevented

	# 6. Efectos críticos: aplican incluso si escudos absorben todo el daño
	var critical_effect := weapon["effect_critical"] if weapon.has("effect_critical") else ""
	var extra_damage_from_critical := 0
	if criticals > 0 and critical_effect != "":
		# Por defecto, un crítico activa su efecto una vez por ataque
		# Si el efecto incluye "Damage+[x]", se suma ese daño
		extra_damage_from_critical := _extract_damage_bonus(critical_effect)
		damage_to_hp += extra_damage_from_critical

	result["damage_dealt"] = damage_to_hp
	result["damage_prevented_by_shield"] = damage_prevented
	result["critical_effect"] = critical_effect

	# 7. Aplicar daño al objetivo
	var new_hp := max(0, target["hp"] - damage_to_hp)
	var target_defeated := false
	var vp_gained := 0

	if new_hp <= 0:
		target_defeated = true
		vp_gained := target["vp"] if target.has("vp") else 0

	result["target_hp_after"] = new_hp
	result["target_defeated"] = target_defeated
	result["victory_points_gained"] = vp_gained
	result["reason"] = ""

	# 8. Actualizar estado en GameState
	if target_defeated:
		game_state.defeat_unit(target_id, attacker["player_id"] if attacker.has("player_id") else -1)
	else:
		# Actualizar HP del objetivo si no fue derrotado
		target["hp"] = new_hp

	return result

# ----------------------------------------------------------------
# Derrota y reaparición
# ----------------------------------------------------------------

# Procesa la derrota completa de una unidad (llamada desde resolve_attack o externamente).
# Aplica: rival gana VP, vuelve a reserva, HP se resetea al máximo, Timeline avanza 2 espacios,
# se pierden estados, se conserva Energy/Upgrades.
func process_defeat(unit_id: String, victor_player_id: int, game_state: GameState) -> void:
	game_state.defeat_unit(unit_id, victor_player_id)

	# Preparar redeploy: HP al máximo, quita estados, avanza Timeline 2 espacios
	game_state.prepare_redeploy(unit_id)

# ----------------------------------------------------------------
# Helpers internos
# ----------------------------------------------------------------

# Extrae el bono de daño de un efecto crítico tipo "Damage+[x]".
func _extract_damage_bonus(effect_text: String) -> int:
	if effect_text == "":
		return 0
	# Buscar patrón "Damage+N" o "Damage + N"
	var regex_result := effect_text.match(/Damage[ ]*\+\s*(\d+)/i)
	if regex_result != null and regex_result.size() > 1:
		return int(regex_result[1])
	return 0

# Simula una tirada de dados para pruebas headless (determinística si se usa randomize con seed).
func roll_dice(count: int, rng: RandomNumberGenerator = null) -> Array[int]:
	var results := []
	for i in range(count):
		var roll := rng.randi_range(1, 10) if rng != null else randi_range(1, 10)
		results.append(roll)
	return results