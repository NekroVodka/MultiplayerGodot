# TacticsDeck.gd
# Sistema de mazo de cartas tácticas para Transformers Tactical Skirmish.
#
# Cada jugador tiene un mazo de exactamente 9 cartas tácticas.
# Se roban 3 al inicio y 3 más al final de la Phase 1.
# No se pueden incluir duplicados de la misma carta.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name TacticsDeck
extends RefCounted

# ----------------------------------------------------------------
# Estado del mazo
# ----------------------------------------------------------------

var deck: Array[TacticsCard] = []        # Cartas restantes en el mazo
var hand: Array[TacticsCard] = []        # Cartas en mano del jugador
var discard_pile: Array[TacticsCard] = [] # Cartas descartadas (usadas)
var drawn_this_phase: int = 0            # Cartas robadas en la phase actual

# ----------------------------------------------------------------
# Inicialización
# ----------------------------------------------------------------

func _init() -> void:
	reset()

func reset() -> void:
	deck = []
	hand = []
	discard_pile = []
	drawn_this_phase = 0

# ----------------------------------------------------------------
# Construcción y validación de mazo
# ----------------------------------------------------------------

# Construye un mazo a partir de una lista de IDs de cartas.
# Retorna true si el mazo es válido (9 cartas, sin duplicados, cumple restricciones).
func build_deck(card_ids: Array[String], squad_units: Array[Dictionary] = []) -> bool:
	reset()

	var card_data := TacticsCard.new()
	var all_cards := card_data.get_all_tactics_cards()
	var seen_ids: Array[String] = []

	if card_ids.size() != 9:
		print("TacticsDeck: El mazo debe tener exactamente 9 cartas, tiene %d" % [card_ids.size()])
		return false

	for card_id in card_ids:
		# Verificar duplicados
		if seen_ids.has(card_id):
			print("TacticsDeck: Carta duplicada en el mazo: %s" % [card_id])
			return false
		seen_ids.append(card_id)

		# Buscar la carta
		var card := card_data.get_tactic_card_by_id(card_id)
		if card == null:
			print("TacticsDeck: Carta no encontrada: %s" % [card_id])
			return false

		# Verificar restricciones de Signature Tag y Trait
		if not card_data.can_include_in_deck(card, squad_units):
			print("TacticsDeck: Carta %s no cumple restricciones de inclusión" % [card_id])
			return false

		deck.append(card.duplicate())

	# Barajar el mazo
	_shuffle()

	return true

# Baraja el mazo (aleatorización simple).
func _shuffle() -> void:
	var n := deck.size()
	for i in range(n - 1, 0, -1):
		var j := randi_range(0, i)
		var temp := deck[i]
		deck[i] = deck[j]
		deck[j] = temp

# ----------------------------------------------------------------
# Robo de cartas
# ----------------------------------------------------------------

# Roba una cantidad de cartas del mazo a la mano.
# Retorna el número de cartas realmente robadas.
func draw(count: int) -> int:
	var drawn := 0
	for i in range(count):
		if deck.size() == 0:
			break
		var card := deck.pop_front()
		hand.append(card)
		drawn += 1
	drawn_this_phase += drawn
	return drawn

# Roba 3 cartas al inicio de la partida.
func draw_initial_hand() -> int:
	return draw(3)

# Roba 3 cartas al final de la Phase 1 (regla oficial).
func draw_phase_1_cards() -> int:
	return draw(3)

# ----------------------------------------------------------------
# Juego de cartas
# ----------------------------------------------------------------

# Juega una carta de la mano (la mueve a descarte).
# Retorna true si se jugó exitosamente.
func play_card(card_id: String) -> bool:
	for i in range(hand.size()):
		if hand[i].card_id == card_id:
			var card := hand[i]
			hand.remove_at(i)
			discard_pile.append(card)
			return true
	return false

# Verifica si una carta está en la mano.
func has_card_in_hand(card_id: String) -> bool:
	for c in hand:
		if c.card_id == card_id:
			return true
	return false

# Obtiene una carta de la mano sin removerla.
func get_card_in_hand(card_id: String) -> TacticsCard:
	for c in hand:
		if c.card_id == card_id:
			return c
	return null

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

func get_deck_size() -> int:
	return deck.size()

func get_hand_size() -> int:
	return hand.size()

func get_discard_size() -> int:
	return discard_pile.size()

func get_drawn_this_phase() -> int:
	return drawn_this_phase

# Verifica si se puede robar más cartas en esta phase (máximo 3 en Phase 1).
func can_draw_more_this_phase() -> bool:
	return drawn_this_phase < 3

# Devuelve un resumen legible del mazo.
func get_summary() -> String:
	var summary := "Mazo: %d | Mano: %d | Descarte: %d | Robado esta phase: %d\n" % [
		deck.size(), hand.size(), discard_pile.size(), drawn_this_phase
	]
	for c in hand:
		summary += "  - %s (%s)\n" % [c.card_name, _effect_type_to_string(c.effect_type)]
	return summary

func _effect_type_to_string(t: int) -> String:
	match t:
		0:
			return "ATTACK"
		1:
			return "COMMAND"
		2:
			return "RESPONSE"
		_:
			return "UNKNOWN"