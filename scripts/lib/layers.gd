class_name Layers
extends RefCounted

# Physics layer bits, mirrored by name in project.godot so the editor agrees.
const WORLD := 1 << 0
const PLAYER := 1 << 1
const ENEMY := 1 << 2
const PLAYER_SHOT := 1 << 3
const PICKUP := 1 << 4
const ENEMY_SHOT := 1 << 5
# Trees and rocks: bodies walk round them, shots fly over.
const SCENERY := 1 << 6
