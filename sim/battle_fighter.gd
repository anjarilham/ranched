class_name BattleFighter
extends RefCounted
## One creature in a fight: where it is, what it is doing and what it has left.
## The ranch's MonsterData is only read, never changed.

## free, windup, strike, recover, hurt, dodge, winded, stunned, sniff, stare, down
var state := "free"
var clock := 0.0
var length := 0.0

var data: MonsterData
var moves: Array = []
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var health := 1.0
var max_health := 1.0
var energy := 0.0

## The move being used, and the path it or a knock-back takes.
var move: Dictionary = {}
var from := Vector2.ZERO
var to := Vector2.ZERO

## The order it is following: "", "closer", "space" or "save".
var order := ""
var order_left := 0.0

## What it suffers from, "" for nothing, and the rest before the next can come.
var ailment := ""
var ailment_left := 0.0
var ailment_length := 1.0
var ailment_rest := 0.0

## Its own idea of where to be, drawn again every few seconds.
var mood_left := 0.0
var mood_gap := 5.0
var mood_turn := 1.0
var mood_pace := 1.0
var patient := false
var think_left := 0.5


static func create(monster: MonsterData, at: Vector2) -> BattleFighter:
	var f := BattleFighter.new()
	f.data = monster
	f.moves = BattleMoves.moves_of(monster)
	f.pos = at
	f.max_health = 80.0 + monster.vigor * 2.5
	f.health = f.max_health
	# A tired creature arrives with less in the tank.
	f.energy = clampf(45.0 - monster.tiredness * 0.35, 10.0, 45.0)
	return f


func signature() -> Dictionary:
	return moves[moves.size() - 1]


## How many moves it has at this distance. None means it is helpless there.
func moves_at(band: String) -> int:
	return moves.filter(func(m: Dictionary) -> bool: return m["band"] == band).size()


func walk_speed() -> float:
	if ailment == "rooted":
		return 0.0
	return (2.0 + minf(data.agility, 60) * 0.035) * (BattleAilments.SLOWED_PACE if ailment == "slowed" else 1.0)


func refill_rate() -> float:
	return 5.5 + minf(data.vigor, 60) * 0.10


func enter(new_state: String, seconds: float) -> void:
	state = new_state
	clock = 0.0
	length = seconds


## How far through the present state it is, from 0 to 1.
func progress() -> float:
	return clampf(clock / length, 0.0, 1.0) if length > 0.0 else 1.0


func health_share() -> float:
	return clampf(health / max_health, 0.0, 1.0)
