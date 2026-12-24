class_name FighterCard
extends RefCounted

# The plank under each fighter on the select screens: what they are like
# and what their moves are called.

const Page := preload("res://src/ui/menu_page.gd")
const Bindings := preload("res://src/ui/key_bindings.gd")

enum { NO_KEYS, KEYBOARD, GAMEPAD }

const ATTACKS: Array[StringName] = [&"attack", &"kick", &"roll"]


# side: 0 left, 1 right. keys: whose button names to show beside the moves.
static func draw(page: Page, side: int, s: Resource, keys: int) -> void:
	var r: Rect2 = Rect2(8 + side * 235, 219, 229, 45)
	page.plank(r, 3 + side * 5)
	page.text(s.blurb, r.position + Vector2(8, 10), Page.SIGN)
	# Bars are relative to the best on the roster.
	var power: float = (s.moves[0].damage + s.moves[1].damage) / 26.0
	var bars: Array = [["Health", s.max_health / 240.0], ["Speed", s.walk / 265.0], ["Power", power]]
	for i in 3:
		var y: float = r.position.y + 21.0 + i * 10.0
		page.text(bars[i][0], Vector2(r.position.x + 8, y), Page.PAPER)
		page.draw_rect(Rect2(r.position.x + 47, y - 6, 42, 6), Page.INK)
		page.draw_rect(Rect2(r.position.x + 48, y - 5, 40.0 * minf(1.0, bars[i][1]), 4), Color(0.9, 0.42, 0.18))
		var line: String = s.moves[i].move_name
		if keys != NO_KEYS:
			line = "%s: %s" % [Bindings.short_key(ATTACKS[i], keys == GAMEPAD), line]
		page.text(line, r.position + Vector2(100, 21 + i * 10), Page.PAPER)
