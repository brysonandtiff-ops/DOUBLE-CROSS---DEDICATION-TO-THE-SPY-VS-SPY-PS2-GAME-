extends Node
class_name ExpressionRig

enum SpyExpr { NEUTRAL, SNEAKY, PANIC, SMUG, SHOCKED, LAUGH, DIZZY }
var current_expression: SpyExpr = SpyExpr.NEUTRAL
signal expression_changed(expr: int)

func set_expression(expr: SpyExpr) -> void:
	if current_expression == expr:
		return
	current_expression = expr
	emit_signal("expression_changed", int(expr))
