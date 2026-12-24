extends Node
## Opções de desenvolvedor (tecla F1 dentro da fase). Valem só neste computador.
## Com elas dá pra testar o jogo rápido: ficar invencível, pular fase, subir de nível...

signal changed

var enabled := false      # vira true na primeira vez que abre o menu
var god := false          # invencível
var no_cooldown := false  # técnica e especial quase sem recarga
var damage_level := 0     # índice em DANOS
var speed_level := 0      # índice em VELOCIDADES
var hp_bonus := 0.0       # vida extra

const DANOS := [1.0, 2.0, 5.0, 10.0, 50.0]
const VELOCIDADES := [1.0, 1.5, 2.0, 3.0]

func _ready() -> void:
	if not InputMap.has_action("dev"):
		InputMap.add_action("dev")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F1
		InputMap.action_add_event("dev", ev)

func damage() -> float:
	return DANOS[damage_level]

func speed() -> float:
	return VELOCIDADES[speed_level]

func extra_hp() -> float:
	return hp_bonus

## Volta tudo ao normal (os testes automáticos chamam isso).
func reset() -> void:
	god = false
	no_cooldown = false
	damage_level = 0
	speed_level = 0
	hp_bonus = 0.0
	changed.emit()
