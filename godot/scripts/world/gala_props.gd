extends RefCounted
## One palette surface per prop. The Area3D still owns physics and trap state.
const Batch = preload("res://scripts/actors/spy_costume_mesh.gd")
const GOLD := Color("#F9B249")
const OAK := Color("#693A32")
const VELVET := Color("#832045")
const INK := Color("#172139")
const CREAM := Color("#FFEDB0")

static func table(parent: Node3D) -> MeshInstance3D:
	var b := Batch.new()
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.36, 0.36]:
			b.block(Vector3(x, -0.06, z), Vector3(0.105, 0.54, 0.105), OAK)
			b.block(Vector3(x, -0.28, z), Vector3(0.12, 0.1, 0.12), GOLD)
	b.block(Vector3(0, 0.19, 0), Vector3(1.5, 0.13, 0.92), OAK)
	b.block(Vector3(0, 0.26, 0), Vector3(1.63, 0.043, 1.02), GOLD)
	b.block(Vector3(0, 0.30, 0), Vector3(1.6, 0.055, 1.0), INK)
	b.block(Vector3(0.42, 0.343, 0), Vector3(0.38, 0.031, 0.54), Color("#D69752"))
	b.block(Vector3(0.44, 0.366, 0), Vector3(0.30, 0.02, 0.41), CREAM)
	b.hoop(0.325, 0.365, 0.19, 0.2, CREAM)
	b.hoop(0.365, 0.535, 0.08, 0.131, CREAM)
	b.hoop(0.531, 0.54, 0.1, 0.1, OAK)
	b.block(Vector3(-0.137, 0.454, 0), Vector3(0.103, 0.087, 0.05), GOLD)
	b.finish()
	return b.mount(parent, "CoffeeTable", Vector3.UP * 0.325)

static func chair(parent: Node3D) -> MeshInstance3D:
	var b := Batch.new()
	b.block(Vector3(0, 0.15, 0), Vector3(1.11, 0.17, 1.04), INK)
	for i: int in 3:
		b.hoop(0.22 + i * 0.096, 0.273 + i * 0.096, 0.33, 0.33, GOLD)
	b.block(Vector3(0, 0.58, 0), Vector3(1.18, 0.21, 1.02), VELVET)
	b.block(Vector3(0, 0.68, 0), Vector3(1.19, 0.03, 1.03), GOLD)
	b.block(Vector3(0, 0.767, 0), Vector3(0.94, 0.15, 0.94), Color("#E94361"))
	b.block(Vector3(0, 1.07, -0.45), Vector3(1.17, 1.05, 0.24), VELVET)
	for side: int in [-1,1]:
		b.block(Vector3(side * 0.531, 0.89, 0), Vector3(0.175, 0.378, 1.09), VELVET)
		b.block(Vector3(side * 0.531, 1.08, 0), Vector3(0.183, 0.06, 1.12), GOLD)
		for y: float in [1.05, 1.34]:
			b.block(Vector3(side * 0.23, y, -0.321), Vector3(0.078, 0.08, 0.032), GOLD)
	b.block(Vector3(0, 1.61, -0.45), Vector3(1.17, 0.08, 0.25), GOLD)
	b.finish()
	return b.mount(parent, "SpringChair")

static func safe_door(parent: Node3D) -> MeshInstance3D:
	var b := Batch.new()
	b.block(Vector3.ZERO, Vector3(1.09, 1.19, 0.096), GOLD)
	b.block(Vector3(0, 0, 0.035), Vector3(1.01, 1.11, 0.09), INK)
	b.block(Vector3(0, 0, 0.113), Vector3(0.72, 0.043, 0.048), GOLD)
	b.block(Vector3(0, 0, 0.113), Vector3(0.043, 0.72, 0.048), GOLD)
	for x: int in [-1,1]:
		for y: int in [-1,1]:
			b.block(Vector3(x * 0.355, y * 0.4, 0.09), Vector3(0.067, 0.067, 0.035), CREAM)
	for y: float in [-0.34, 0.34]:
		b.block(Vector3(-0.544, y, 0.035), Vector3(0.092, 0.18, 0.11), GOLD)
	b.finish()
	return b.mount(parent, "BrassDoor", Vector3(0, 0.69, 0.46))
