class_name Hud
extends CanvasLayer
## 畫面上的資訊：生命、燈火、頭目血條、操作提示、對話；右上的設定齒輪（按下去開暫停，menus.md 第 4 節）。

## 點了右上的齒輪（main.gd 開暫停選單）
signal gear_pressed

var health_ratio := 1.0
## 暫停鈕下面的小字「M 地圖」（試玩回報 #5：地圖其實有，但畫面上沒提示）；空字串不畫，觸控模式不畫
var map_hint := ""
const MAP_HINT_BASELINE := 90.0
const MAP_HINT_SIZE := 18
## 原本 14 號、0.7 透明，在亮背景上幾乎看不到（Kai 12/19）；改大、加深色描邊
const MAP_HINT_ALPHA := 0.92
var energy_ratio := 1.0
## 星辰被動的集氣（-1 = 還沒有群組，不畫）
var star_ratio := -1.0
var star_active := false
var boss_ratio := -1.0
## 主角倒下、燈熄了（PlayerDeath A3）：徽章裡的燈籠暗到 0.55、燈光收掉，重生 300 ms 後亮回來
var lantern_out := false
var boss_name := ""
var boss_shell := false
## 技能欄：每格 {"key", "name", "icon", "cd"（0 好了，1 剛用掉）, "usable"}，main.gd 每格更新
var skills: Array = []
var spirit_kit: SpiritKit
## 拿到的旅程能力名稱（霧行、沙行⋯）
var abilities: Array = []
## 月華格數（0–3），畫在燈火條右端下面三顆星（用技能欄「星火」圖示縮小，滿了亮、沒滿暗）
var lunar := 0
## 鈴心：撿到幾枚／共幾枚（撿到第一枚後才顯示）
var bellhearts := 0
var bellheart_total := 3
const LUNAR_ICON_SIZE := 20.0
const LUNAR_STEP := 24.0
## 扣血時的延遲白條，慢慢追上現在的血量
var _health_trail := 1.0
var _boss_trail := 1.0
var _trail_hold_until := 0.0
var _last_health := 1.0
var _now := 0.0
var lines: Array = []
## 對話框打開時（main.gd 每格設定）：技能欄、提示、字幕、橫幅都先收起來（計時暫停，對話完再接著顯示），對話框不會蓋到 HUD
var dialogue_open := false
## 對話框在畫面上方（DialogueBox.top）：這時左上的生命和燈火也收起來，面板不會蓋到它們
var dialogue_top := false
## 觸控裝置：技能欄不顯示鍵盤按鍵字（螢幕上已有對應的觸控按鈕）
var touch_mode := false
## 這一夜的字幕加淡深色底（第七夜的地面是淺色欄杆，字看不清楚）
var subtitle_backing := false
var line_until := 0.0
var hint_until := 0.0
var banner_until := 0.0
## 橫幅最後幾毫秒淡出（0 = 不淡出，時間到就消失；倒下的「燈火熄了……」用）
var banner_fade_ms := 0.0
## 角落的淡顯小字（目前沒有使用者：Backspace 重來改到標題的「新的旅程」）：對話框開著也看得到
var corner_from := 0.0
var corner_until := 0.0

var _bars: Control
## ChatGPT 畫的介面框、技能圖示、能力圖示（沒有圖就不畫，不再用程式畫幾何圖形）
const UI_DIR := "res://assets/ui/"
const SKILL_ICONS := {"claw": 1, "star": 2, "dash": 3, "lantern": 4}
const ABILITY_ICONS := {"mistStep": 1, "paperKite": 2, "sandWalk": 3, "inkLine": 4}
## 影偶、星潛還沒有專用圖示（ability_5 燈籠、ability_6 書都不是這兩個）。**暫代**：同一套能力圓章的外環
## （ability_RING_BASE 那張的外環，中間遮掉）＋石板底＋遊戲裡已有的美術縮小放進圓心，等美術部的新圖。
## art 圖、region 原圖像素範圍（正方形）、tint 染色。有新圖後加進 ABILITY_ICONS、從這裡拿掉就好
const ABILITY_RING_BASE := 4
const ABILITY_STAND_INS := {
	"puppetThrust": {"art": "res://assets/enemies/shadow-puppet-side.webp", "region": Rect2(40, 0, 119, 119), "tint": Color(1, 1, 1)},
	"starDive": {"art": "res://assets/fx/star_spark.webp", "region": Rect2(248, 72, 130, 130), "tint": Color(0.9, 0.88, 0.85)},
}
## 能力圓章：26×26，從燈火條左端 +10 起每 30 一個，中心 y（Sprint 3 第三輪：整組框底從 97 變 71，圓章從 116 上移到 100）
const ABILITY_SIZE := 26.0
const ABILITY_STEP := 38.0
## 圓章下面標能力名稱（Kai 12/19：先用字，不等美術出小標籤圖）；兩個字 13 號約 26 寬，間隔 38 留 12
const ABILITY_LABEL_SIZE := 13
const ABILITY_LABEL_DY := 15.0
const ABILITY_Y := 100.0
## 暫代圓章的比例（以圓章寬為 1）：外環內緣半徑 0.40（ability 圖 96 像素裡約 38.5）、
## 圓心美術的正方形半寬 0.42（比內緣大一點，四角由圓形遮掉，不會看到方形的邊）
const STAND_IN_INNER_R := 0.40
const STAND_IN_ART_HALF := 0.42
const STAND_IN_SLATE_TINT := Color(1.25, 1.3, 1.45)
## 外環用 ability 圖本身（TEXTURE），圓心換成石板底＋美術。美術縮小時一個畫面像素取 4×4 點平均（圖沒有 mipmap 也不會鋸齒）
const STAND_IN_SHADER := """
shader_type canvas_item;
uniform sampler2D art_tex : filter_linear;
uniform vec4 art_region;
uniform vec4 art_tint = vec4(1.0);
uniform sampler2D slate_tex : filter_linear;
uniform vec4 slate_region;
uniform vec4 slate_tint = vec4(1.0);
uniform float inner_r = 0.4;
uniform float art_half = 0.42;
void fragment() {
	vec4 ring = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5));
	float inside = 1.0 - smoothstep(inner_r - 0.02, inner_r, d);
	vec3 back = texture(slate_tex, slate_region.xy + UV * slate_region.zw).rgb * slate_tint.rgb;
	vec2 t = (UV - vec2(0.5 - art_half)) / (2.0 * art_half);
	vec2 au = art_region.xy + clamp(t, 0.0, 1.0) * art_region.zw;
	vec2 duv = vec2(dFdx(au.x), dFdy(au.y));
	vec3 acc = vec3(0.0);
	float a = 0.0;
	for (int i = 0; i < 4; i++) {
		for (int j = 0; j < 4; j++) {
			vec4 c = texture(art_tex, au + (vec2(float(i), float(j)) - 1.5) / 4.0 * duv);
			acc += c.rgb * c.a;
			a += c.a;
		}
	}
	vec3 art = acc / max(a, 0.0001) * art_tint.rgb;
	a = a / 16.0;
	vec3 inner = mix(back, art, a);
	COLOR = vec4(mix(ring.rgb, inner, inside), mix(ring.a, 1.0, inside));
}
"""
var ui := {}
var ui_meta := {}
var _hint: Label
## 暫代圓章的節點（id → TextureRect，套 STAND_IN_SHADER）
var _stand_ins := {}
const STAR_CHARM := "res://assets/ui/panels/star_charm.webp"
const STAR_CHARM_K := 0.14
const STAR_CHARM_CENTER := Vector2(128, 129)
const STAR_CHARM_SIZE := Vector2(256, 260)
## 星辰圓章中心（Sprint 3 第三輪）：放在整組框右邊菱形尖端外 8 px，和框的中線對齊
const STAR_CHARM_AT := Vector2(469, 43)
## 畫面上主角腳底最低到 y 576：鏡頭 y 夾在 300–420、拉近 1.2 倍，地面 600 → 360 + (600 − 420) × 1.2
const HERO_FEET_SCREEN_MAX := 576.0
## 字型行高（約 1.3 倍字級）
const LINE_HEIGHT_K := 1.3
const DIALOGUE_SIZE := 24
const HINT_SIZE := 22
const BOSS_NAME_SIZE := 20
const BANNER_SIZE := 30
## 頭目戰時橫幅也放進地面那一行，字縮成和字幕一樣大，才不會壓到頭目名字
const BANNER_BOSS_SIZE := 24
const CORNER_SIZE := 16
const CORNER_FADE_IN := 300.0
const CORNER_FADE_OUT := 800.0
## 字幕加淡深色底的夜晚（1 起算）。底用對話框面板圖中間的石板（不畫方塊），四邊切成細條、透明度往外遞減，邊緣是淡掉的
const SUBTITLE_BACKING_NIGHTS := [7]
const BACKING_SRC := Rect2(170, 150, 1360, 180)
const BACKING_H := 44.0
const BACKING_PAD := 44.0
## 石板本身約 (62, 64, 62)、透明度 0.87，和第七夜偏暗的地面差不多，直接疊看不出來；
## 再壓暗成約 (31, 32, 34)、透明度 0.7，淺色欄杆上（約 170）會壓到 80 左右，字看得清楚
const BACKING_ALPHA := 0.8
const BACKING_TINT := Color(0.5, 0.5, 0.55)
## 淡邊：左右各 BACKING_FADE_COLS 條、上下各 BACKING_FADE_ROWS 條
const BACKING_FADE_COLS := 6
const BACKING_FADE_ROWS := 3
const BACKING_FADE_W := 56.0
var _dialogue: Label
var _banner: Label
var _center: Label
var _corner: Label
var _banner_size := BANNER_SIZE
## 右上齒輪：gear_shown 由 main.gd 每格設（暫停、轉場時不顯示）；_gear_hit 是點擊區（1180, 0, 100, 96）
var gear_shown := true
var _gear_hit: Control
var _gear_ring: TextureRect
var _gear_layer: Control
var _gear_hover := false
var _gear_down := false
## 齒輪的暫代（M7 settings_icon 還沒到）：能力圓章 ability_4 的外環＋石板底（同一個暫代 shader，圓心不放美術），中間程式字型「‖」
const GEAR_GLYPH := "‖"
const GEAR_ALPHA := 0.8


func _ready() -> void:
	layer = 10
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	if FileAccess.file_exists(UI_DIR + "frames.json"):
		ui_meta = JSON.parse_string(FileAccess.get_file_as_string(UI_DIR + "frames.json"))
		for key in ui_meta:
			ui[key] = load(UI_DIR + key + ".webp")
	for icon in SKILL_ICONS:
		var path := UI_DIR + "skill_%d.webp" % SKILL_ICONS[icon]
		if ResourceLoader.exists(path):
			ui["skill_" + icon] = load(path)
	for id in ABILITY_ICONS:
		var path := UI_DIR + "ability_%d.webp" % ABILITY_ICONS[id]
		if ResourceLoader.exists(path):
			ui["ability_" + id] = load(path)
	# 星辰被動的小圓章（美術部 assets/ui/panels，0.14 倍要開 mipmap）
	if ResourceLoader.exists(STAR_CHARM):
		ui["star_charm"] = load(STAR_CHARM)
	_bars.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_bars)
	# 字幕的淡深色底（第七夜）：畫在字的後面
	if ResourceLoader.exists(DialogueBox.PANEL_DIR + "dialogue_panel.webp"):
		ui["panel"] = load(DialogueBox.PANEL_DIR + "dialogue_panel.webp")
	var rows := text_rows(false)
	_hint = _make_label(Vector2(0, rows.hint), HINT_SIZE, Color(0.95, 0.9, 0.78))
	_dialogue = _make_label(Vector2(0, rows.dialogue), DIALOGUE_SIZE, Color(1, 0.96, 0.86))
	_banner = _make_label(Vector2(0, rows.banner), BANNER_SIZE, Color(1.0, 0.85, 0.55))
	_center = _make_label(Vector2(0, 300), 40, Color(1, 0.95, 0.85))
	_corner = _make_label(Vector2(0, 0), CORNER_SIZE, Color(0.95, 0.9, 0.78))
	_corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_corner.autowrap_mode = TextServer.AUTOWRAP_OFF
	_corner.visible = false
	_make_stand_ins()
	_make_gear()
	_make_skill_hits()


## 右上齒輪：點擊區（吃滑鼠、觸控，不吃鍵盤焦點）＋暫代圓章
func _make_gear() -> void:
	_gear_hit = Control.new()
	_gear_hit.position = MenuFlow.GEAR_HIT.position
	_gear_hit.size = MenuFlow.GEAR_HIT.size
	_gear_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_gear_hit.focus_mode = Control.FOCUS_NONE
	_gear_hit.gui_input.connect(_on_gear_input)
	_gear_hit.mouse_entered.connect(func(): _gear_hover = true)
	_gear_hit.mouse_exited.connect(func():
		_gear_hover = false
		_gear_down = false)
	add_child(_gear_hit)
	if not MenuArt.has("settings_icon"):
		_make_gear_ring()
	# 齒輪圖／暫代的「‖」畫在外環上面
	_gear_layer = Control.new()
	_gear_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gear_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gear_layer.draw.connect(func(): _draw_gear(_gear_layer, _gear_layer.get_theme_default_font()))
	add_child(_gear_layer)


func _make_gear_ring() -> void:
	var ring_path := UI_DIR + "ability_%d.webp" % ABILITY_RING_BASE
	if not ResourceLoader.exists(ring_path) or not ui.has("panel"):
		return
	var ring: Texture2D = load(ring_path)
	var shader := Shader.new()
	shader.code = STAND_IN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	# 圓心不放美術：取外環圖左上角全透明的一小塊，圓心就只剩石板底
	mat.set_shader_parameter("art_tex", ring)
	mat.set_shader_parameter("art_region", stand_in_uv(Rect2(0, 0, 4, 4), ring.get_size()))
	mat.set_shader_parameter("art_tint", Vector4(1, 1, 1, 1))
	mat.set_shader_parameter("slate_tex", ui.panel)
	mat.set_shader_parameter("slate_region", stand_in_uv(SLOT_BACK_SRC, (ui.panel as Texture2D).get_size()))
	mat.set_shader_parameter("slate_tint", Vector4(STAND_IN_SLATE_TINT.r, STAND_IN_SLATE_TINT.g, STAND_IN_SLATE_TINT.b, 1.0))
	mat.set_shader_parameter("inner_r", STAND_IN_INNER_R)
	mat.set_shader_parameter("art_half", STAND_IN_ART_HALF)
	_gear_ring = TextureRect.new()
	_gear_ring.texture = ring
	_gear_ring.material = mat
	_gear_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gear_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_gear_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_ring.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_gear_ring.position = MenuFlow.GEAR_RECT.position
	_gear_ring.size = MenuFlow.GEAR_RECT.size
	add_child(_gear_ring)


func _on_gear_input(event: InputEvent) -> void:
	if not gear_shown:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_gear_down = true
		elif _gear_down:
			_gear_down = false
			gear_pressed.emit()
		_gear_hit.accept_event()


## 齒輪這一格的透明度、亮度、縮放（平常 0.8；滑鼠移上去 1.0 亮 1.15；按下 0.85、縮 0.94）
func gear_look() -> Dictionary:
	if _gear_down:
		return {"alpha": 1.0, "bright": 0.85, "scale": 0.94}
	if _gear_hover:
		return {"alpha": 1.0, "bright": 1.15, "scale": 1.0}
	return {"alpha": GEAR_ALPHA, "bright": 1.0, "scale": 1.0}


func set_gear_shown(on: bool) -> void:
	gear_shown = on
	_place_gear()


func _place_gear() -> void:
	if _gear_hit == null:
		return
	_gear_hit.visible = gear_shown
	if _gear_layer != null:
		_gear_layer.queue_redraw()
	var look := gear_look()
	var r := MenuFlow.GEAR_RECT
	var s: float = look.scale
	if _gear_ring != null:
		_gear_ring.visible = gear_shown
		_gear_ring.size = r.size * s
		_gear_ring.position = r.get_center() - r.size * s / 2.0
		_gear_ring.self_modulate = Color(look.bright, look.bright, look.bright, look.alpha)


func _draw_gear(c: Control, font: Font) -> void:
	if font == null:
		font = ThemeDB.fallback_font
	if not gear_shown:
		return
	var look := gear_look()
	var r := MenuFlow.GEAR_RECT
	if map_hint != "" and not touch_mode:
		var mp := Vector2(MenuFlow.GEAR_HIT.position.x, MAP_HINT_BASELINE)
		c.draw_string_outline(font, mp, map_hint, HORIZONTAL_ALIGNMENT_CENTER, MenuFlow.GEAR_HIT.size.x, MAP_HINT_SIZE,
			SKILL_TEXT_OUTLINE, Color(SKILL_TEXT_OUTLINE_COLOR, SKILL_TEXT_OUTLINE_COLOR.a * look.alpha))
		c.draw_string(font, mp, map_hint, HORIZONTAL_ALIGNMENT_CENTER,
			MenuFlow.GEAR_HIT.size.x, MAP_HINT_SIZE, Color(0.97, 0.93, 0.82, MAP_HINT_ALPHA * look.alpha))
	var s: float = look.scale
	var dest := Rect2(r.get_center() - r.size * s / 2.0, r.size * s)
	var tint := Color(look.bright, look.bright, look.bright, look.alpha)
	var icon := MenuArt.tex("settings_icon")
	if icon != null:
		c.draw_texture_rect(icon, dest, false, tint)
		return
	if _gear_ring == null:
		return
	# 暫代：圓章中間寫「‖」（暫停的記號）
	var size := 22
	var w := font.get_string_size(GEAR_GLYPH, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(font, Vector2(r.get_center().x - w / 2.0, r.get_center().y + size * 0.36), GEAR_GLYPH, HORIZONTAL_ALIGNMENT_LEFT, -1, size,
		Color(1.0, 0.86, 0.6, look.alpha) * Color(look.bright, look.bright, look.bright, 1.0))


## 暫停時 HUD 整體壓暗（k = 1 還原）
## 暫停時把地面那行字（提示、字幕、橫幅、中央字、角落字）先藏起來，不和暫停選單的操作提示疊在一起；
## 字幕計時本來就跟著停，關掉暫停後原樣出現
func set_texts_hidden(on: bool) -> void:
	for label in [_hint, _dialogue, _banner, _center, _corner]:
		if label != null:
			(label as Label).self_modulate.a = 0.0 if on else 1.0


func set_dim(k: float) -> void:
	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate = Color(k, k, k, (child as CanvasItem).modulate.a)


## 影偶、星潛的暫代圓章：同一套圓章的外環＋石板底＋已有的美術（見 ABILITY_STAND_INS）
func _make_stand_ins() -> void:
	var ring_path := UI_DIR + "ability_%d.webp" % ABILITY_RING_BASE
	if not ResourceLoader.exists(ring_path) or not ui.has("panel"):
		return
	var ring: Texture2D = load(ring_path)
	var slate: Texture2D = ui.panel
	var shader := Shader.new()
	shader.code = STAND_IN_SHADER
	for id in ABILITY_STAND_INS:
		var def: Dictionary = ABILITY_STAND_INS[id]
		if not ResourceLoader.exists(String(def.art)):
			continue
		var art: Texture2D = load(String(def.art))
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("art_tex", art)
		mat.set_shader_parameter("art_region", stand_in_uv(def.region, art.get_size()))
		var tint: Color = def.tint
		mat.set_shader_parameter("art_tint", Vector4(tint.r, tint.g, tint.b, 1.0))
		mat.set_shader_parameter("slate_tex", slate)
		mat.set_shader_parameter("slate_region", stand_in_uv(SLOT_BACK_SRC, slate.get_size()))
		mat.set_shader_parameter("slate_tint", Vector4(STAND_IN_SLATE_TINT.r, STAND_IN_SLATE_TINT.g, STAND_IN_SLATE_TINT.b, 1.0))
		mat.set_shader_parameter("inner_r", STAND_IN_INNER_R)
		mat.set_shader_parameter("art_half", STAND_IN_ART_HALF)
		var node := TextureRect.new()
		node.texture = ring
		node.material = mat
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.stretch_mode = TextureRect.STRETCH_SCALE
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		node.size = Vector2(ABILITY_SIZE, ABILITY_SIZE)
		node.visible = false
		add_child(node)
		_stand_ins[id] = node


## 原圖像素範圍 → 0–1 的 UV（x, y, w, h）
static func stand_in_uv(region: Rect2, tex_size: Vector2) -> Vector4:
	return Vector4(region.position.x / tex_size.x, region.position.y / tex_size.y, region.size.x / tex_size.x, region.size.y / tex_size.y)


## 能力圓章：拿到幾個就排幾個，依序、中間不留空位。每個 {"id", "dest", "kind"}：
## kind "icon" 用 ability_N 圖示、"stand_in" 用暫代圓章、"none" 沒有圖（測試會抓）（純計算，畫圖和測試共用）
static func ability_badges_for(ids: Array) -> Array:
	var out: Array = []
	for i in ids.size():
		var id := String(ids[i])
		var at := Vector2(ENERGY_BAR.position.x + 10.0 + i * ABILITY_STEP, ABILITY_Y)
		var kind := "none"
		if ABILITY_ICONS.has(id):
			kind = "icon"
		elif ABILITY_STAND_INS.has(id):
			kind = "stand_in"
		out.append({"id": id, "dest": Rect2(at - Vector2(ABILITY_SIZE, ABILITY_SIZE) / 2.0, Vector2(ABILITY_SIZE, ABILITY_SIZE)), "kind": kind})
	return out


## 第 i 顆月華的位置：燈火條右端下方，由右往左排
## 鈴心字的位置：和月華同一列，貼著生命條左端
static func bellheart_label_at() -> Vector2:
	return Vector2(ENERGY_BAR.position.x, lunar_rect(0).end.y - 4.0)


static func lunar_rect(i: int) -> Rect2:
	var x := ENERGY_BAR.end.x - LUNAR_ICON_SIZE - (Parry.LUNAR_MAX - 1 - i) * LUNAR_STEP
	return Rect2(x, ENERGY_BAR.end.y + 10.0, LUNAR_ICON_SIZE, LUNAR_ICON_SIZE)


## 圓章下的名字（霧行、紙鳶…），沒登記的能力不標
static func ability_label(id: String) -> String:
	return String((Journey.ABILITIES.get(id, {}) as Dictionary).get("name", ""))


## 名字的基線起點：寬 ABILITY_STEP、以圓章為中心，圓章下緣再往下 ABILITY_LABEL_DY
static func ability_label_pos(badge: Rect2) -> Vector2:
	return Vector2(badge.get_center().x - ABILITY_STEP / 2.0, badge.end.y + ABILITY_LABEL_DY)


## 這一格 HUD 要畫的能力圓章（照 abilities，main.gd 每格設成 Journey.abilities）
func ability_badges() -> Array:
	return ability_badges_for(abilities)


## 左上（生命、燈火、能力）這一格有沒有顯示：對話框在上方時收起來
func vitals_shown() -> bool:
	return not (dialogue_open and dialogue_top)


func _place_stand_ins() -> void:
	var shown := {}
	if vitals_shown():
		for badge in ability_badges():
			if badge.kind == "stand_in" and _stand_ins.has(badge.id):
				var node: TextureRect = _stand_ins[badge.id]
				node.position = badge.dest.position
				node.size = badge.dest.size
				shown[badge.id] = true
	for id in _stand_ins:
		_stand_ins[id].visible = shown.has(id)


func _make_label(at: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	# 左右各留 80 像素安全邊界，長句自動換行，不會被畫面邊緣切掉
	label.position = Vector2(80.0, at.y)
	label.size = Vector2(1120, 60)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label


func show_hint(text: String, now: float, ms: float = 4500.0) -> void:
	_hint.text = text
	hint_until = now + ms


static func corner_alpha(now: float, from: float, until: float) -> float:
	if now < from or now >= until:
		return 0.0
	return clampf((now - from) / CORNER_FADE_IN, 0.0, 1.0) * clampf((until - now) / CORNER_FADE_OUT, 0.0, 1.0)


## 角落小字的位置：對話框在上方（或沒有對話）時放右下的地面帶，對話框在下方時放右上
static func corner_rect(open: bool, top: bool) -> Rect2:
	if open and not top:
		return MenuFlow.CORNER_TOP_RECT
	return Rect2(956, 686, 300, 24)


func show_banner(text: String, now: float, ms: float = 2600.0, fade_ms: float = 0.0) -> void:
	_banner.text = text
	banner_until = now + ms
	banner_fade_ms = fade_ms


func banner_text() -> String:
	return _banner.text if _banner else ""


## 橫幅的不透明度：fade_ms > 0 時最後 fade_ms 毫秒線性淡到 0
static func banner_alpha(now: float, until: float, fade_ms: float) -> float:
	if now >= until:
		return 0.0
	if fade_ms <= 0.0:
		return 1.0
	return clampf((until - now) / fade_ms, 0.0, 1.0)


func say(new_lines: Array, now: float) -> void:
	lines = new_lines.duplicate()
	_next_line(now)


func advance_dialogue(now: float) -> void:
	if not lines.is_empty() or now < line_until:
		_next_line(now)


func _next_line(now: float) -> void:
	if lines.is_empty():
		_dialogue.text = ""
		line_until = 0.0
		return
	_dialogue.text = lines.pop_front()
	# 字幕速度（設定）：慢 4400／標準 3400／快 2600 ms
	line_until = now + GameSettings.subtitle_ms()


func show_center(text: String) -> void:
	_center.text = text


func center_text() -> String:
	return _center.text


func tick(now: float) -> void:
	var dt := maxf(0.0, now - _now)
	_now = now
	if health_ratio < _last_health:
		_trail_hold_until = now + 450.0
	_last_health = health_ratio
	if health_ratio > _health_trail:
		_health_trail = health_ratio
	elif now > _trail_hold_until:
		_health_trail = move_toward(_health_trail, health_ratio, 0.012)
	if boss_ratio < 0.0:
		_boss_trail = 1.0
	elif boss_ratio > _boss_trail:
		_boss_trail = boss_ratio
	else:
		_boss_trail = move_toward(_boss_trail, boss_ratio, 0.006)
	var boss_on := boss_ratio >= 0.0
	var hint_on := now < hint_until
	var line_on := line_until > 0.0 and now < line_until
	var banner_on := now < banner_until
	# 對話時提示、字幕、橫幅都先收起來，計時暫停，對話完再接著顯示
	# 頭目戰時三個共用地面那一行，一次只顯示一個（橫幅＞提示＞字幕），沒輪到的計時暫停
	var turn := ""
	if not dialogue_open:
		turn = ground_row_pick(banner_on, hint_on, line_on) if boss_on else "all"
	if hint_on and turn != "all" and turn != "hint":
		hint_until += dt
	if line_on and turn != "all" and turn != "line":
		line_until += dt
	if banner_on and turn != "all" and turn != "banner":
		banner_until += dt
	if now >= line_until and line_until > 0.0:
		_next_line(now)
	_hint.visible = hint_on and (turn == "all" or turn == "hint")
	_dialogue.visible = turn == "all" or turn == "line"
	_banner.visible = banner_on and (turn == "all" or turn == "banner")
	_banner.modulate.a = banner_alpha(now, banner_until, banner_fade_ms)
	var rows := text_rows(boss_on)
	_hint.position.y = rows.hint
	_dialogue.position.y = rows.dialogue
	_banner.position.y = rows.banner
	var want := BANNER_BOSS_SIZE if boss_on else BANNER_SIZE
	if want != _banner_size:
		_banner_size = want
		_banner.add_theme_font_size_override("font_size", want)
	var ca := corner_alpha(now, corner_from, corner_until)
	_corner.visible = ca > 0.0
	if _corner.visible:
		var cr := corner_rect(dialogue_open, dialogue_top)
		_corner.position = cr.position
		_corner.size = cr.size
		_corner.modulate.a = ca
	_place_stand_ins()
	_place_gear()
	_bars.queue_redraw()


func _draw_bars() -> void:
	var c := _bars
	var font: Font = c.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	# 第七夜地面帶的字底：最先畫，壓在技能欄、血條和字的下面（_bars 在所有 Label 之前）
	_draw_backings(c)
	# 對話框在上方時面板會經過左上角，生命和燈火先收起來（對話時世界暫停，血量不會變）
	if vitals_shown():
		_draw_vitals(c, font)
	if not dialogue_open:
		_draw_skills(c, font)
		if spirit_kit:
			_draw_spirit(c)
	if boss_ratio >= 0.0:
		_draw_boss_bar(c, font)


## 字幕、提示、橫幅的位置（label 的上緣 y）
## - 字幕一律在主角腳底（HERO_FEET_SCREEN_MAX）下面的地面帶，不再壓到主角
## - 沒有頭目：字幕 582、提示 626（技能欄在左下 x 24–262，提示置中不會碰到）、橫幅 150
## - 頭目戰：提示和橫幅都放進技能欄上方那一行（582，和字幕同一行，一次只顯示一個，見 ground_row_pick）。
##   之前提示放上方 y 196，壓在頭目頭上（Sprint 1 QA 複驗 P2）；頭目戰鏡頭 y 固定（BossOutro.camera_y），
##   頭目和主角的腳都在 576 以上，這一行在腳底和頭目名字（618）之間，誰都不壓
static func text_rows(boss_on: bool) -> Dictionary:
	if boss_on:
		return {"dialogue": 582.0, "hint": 582.0, "banner": 582.0}
	return {"dialogue": 582.0, "hint": 626.0, "banner": 150.0}


## 頭目戰時地面那一行輪到誰：橫幅（短、最要緊）＞提示＞字幕；都沒有回傳 ""
static func ground_row_pick(banner_on: bool, hint_on: bool, line_on: bool) -> String:
	if banner_on:
		return "banner"
	if hint_on:
		return "hint"
	if line_on:
		return "line"
	return ""


## 字幕淡深色底的範圍：以那一行字為中心、高 BACKING_H，寬度跟著字
static func subtitle_backing_rect(text_w: float, row_y: float = 582.0, font_size: int = DIALOGUE_SIZE) -> Rect2:
	var w := clampf(text_w + BACKING_PAD * 2.0, 200.0, 1160.0)
	var cy := row_y + font_size * LINE_HEIGHT_K / 2.0
	# 和左下技能欄同一高度時（沒有頭目時的提示行）寬度收窄，不蓋到技能欄
	var skills := skill_bar_rect()
	if cy + BACKING_H / 2.0 > skills.position.y:
		w = minf(w, 2.0 * (640.0 - skills.end.x - 8.0))
	return Rect2(640.0 - w / 2.0, cy - BACKING_H / 2.0, w, BACKING_H)


## 底圖從石板中間裁一塊和畫面上同比例的區域，等比例縮小（不放大、不變形）
static func subtitle_backing_src(dest: Rect2) -> Rect2:
	var k := minf(1.0, maxf(dest.size.x / BACKING_SRC.size.x, dest.size.y / BACKING_SRC.size.y))
	var src_w := dest.size.x / k
	var src_h := dest.size.y / k
	var c := BACKING_SRC.get_center()
	return Rect2(c.x - src_w / 2.0, c.y - src_h / 2.0, src_w, src_h)


## 底切成格子：左右淡邊各 BACKING_FADE_COLS 條、上下各 BACKING_FADE_ROWS 條，透明度往外遞減（純計算，測試用）。
## 每格 {"dest", "src", "a"}，src 和 dest 同比例對應
static func backing_cells(dest: Rect2, src: Rect2) -> Array:
	var fade_w := minf(BACKING_FADE_W, dest.size.x * 0.25)
	var fade_h := dest.size.y * 0.3
	var xs: Array = []   # [起點比例, 寬度比例, 透明度]
	for i in BACKING_FADE_COLS:
		xs.append([fade_w * i / BACKING_FADE_COLS, fade_w / BACKING_FADE_COLS, (i + 0.5) / BACKING_FADE_COLS])
	xs.append([fade_w, dest.size.x - fade_w * 2.0, 1.0])
	for i in BACKING_FADE_COLS:
		xs.append([dest.size.x - fade_w + fade_w * i / BACKING_FADE_COLS, fade_w / BACKING_FADE_COLS, 1.0 - (i + 0.5) / BACKING_FADE_COLS])
	var ys: Array = []
	for j in BACKING_FADE_ROWS:
		ys.append([fade_h * j / BACKING_FADE_ROWS, fade_h / BACKING_FADE_ROWS, (j + 0.5) / BACKING_FADE_ROWS])
	ys.append([fade_h, dest.size.y - fade_h * 2.0, 1.0])
	for j in BACKING_FADE_ROWS:
		ys.append([dest.size.y - fade_h + fade_h * j / BACKING_FADE_ROWS, fade_h / BACKING_FADE_ROWS, 1.0 - (j + 0.5) / BACKING_FADE_ROWS])
	var kx := src.size.x / dest.size.x
	var ky := src.size.y / dest.size.y
	var out: Array = []
	for cy: Array in ys:
		for cx: Array in xs:
			out.append({
				"dest": Rect2(dest.position.x + float(cx[0]), dest.position.y + float(cy[0]), float(cx[1]), float(cy[1])),
				"src": Rect2(src.position.x + float(cx[0]) * kx, src.position.y + float(cy[0]) * ky, float(cx[1]) * kx, float(cy[1]) * ky),
				"a": float(cx[2]) * float(cy[2]),
			})
	return out


## 字幕、提示、橫幅：只在這一夜要加底、那行字看得到、而且落在地面帶（主角腳底以下）時畫
func _draw_backings(c: Control) -> void:
	if not subtitle_backing or not ui.has("panel"):
		return
	var tex: Texture2D = ui.panel
	for pair: Array in [[_dialogue, DIALOGUE_SIZE], [_hint, HINT_SIZE], [_banner, _banner_size]]:
		var label: Label = pair[0]
		var font_size: int = pair[1]
		if not label.visible or label.text == "" or label.position.y < HERO_FEET_SCREEN_MAX:
			continue
		var font: Font = label.get_theme_font("font")
		if font == null:
			font = ThemeDB.fallback_font
		var w := minf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 1120.0)
		var dest := subtitle_backing_rect(w, label.position.y, font_size)
		for cell in backing_cells(dest, subtitle_backing_src(dest)):
			c.draw_texture_rect_region(tex, cell.dest, cell.src, Color(BACKING_TINT, BACKING_ALPHA * float(cell.a)))


## 頭目名字字的上下範圍（_draw_boss_bar 畫在血條上方，基線 BOSS_BAR_Y − 34）
const BOSS_BAR_Y := 672.0


static func boss_name_band() -> Vector2:
	var baseline := BOSS_BAR_Y - 34.0
	return Vector2(baseline - BOSS_NAME_SIZE, baseline + BOSS_NAME_SIZE * 0.3)


## 技能欄：格子 52、間隔 16（驗收 P3：外框 slot.webp 縮到高 66 時寬約 67.6，左右菱形尖端各凸出格子約 7，
## 間隔 10 時相鄰兩格的菱形疊約 6 像素）。間隔拉到 16，外框圖左右再各裁掉 SLOT_TRIM 欄（只有菱形最尖那 3 列碰得到，
## 畫面上約 1 像素），相鄰兩格的菱形尖端之間留約 2.5 像素；最右一格外框到 x 約 287，不碰頭目條框（約 290 起）
const SKILL_SIZE := 52.0
const SKILL_GAP := 16.0
const SKILL_FRAME_H := 66.0
const SLOT_TEX_SIZE := Vector2(128, 125)
const SLOT_TRIM := 2.0
## 按鍵字（X、C、Shift、V）：放在外框下面置中，不壓在圖示上（驗收 P4）。
## 這幾個字沒有下伸部，字頂約在基線上 SKILL_KEY_CAP 倍字級處
const SKILL_KEY_CAP := 0.75
const SKILL_KEY_SIZE := 13
const SKILL_KEY_DY := 11.0
## 技能欄離畫面底的距離：按鍵字的下伸部（Shift 的 f、h）要留在畫面裡，不貼邊被切（apple-design：12/19）
const SKILL_BOTTOM := 25.0
const SKILL_NAME_SIZE := 13
## 技能名稱的基線在格子上緣往上幾像素（外框只比格子高 7，名稱不碰外框尖角）
const SKILL_NAME_DY := 9.0
## 字的深色描邊：地板花紋很雜，小字要描邊才讀得到（apple-design：活力字 vibrancy）
const SKILL_TEXT_OUTLINE := 4
const SKILL_TEXT_OUTLINE_COLOR := Color(0.06, 0.05, 0.04, 0.85)
## 按下時（鍵盤或滑鼠，按下那一格就變）：圖示縮到 94%、外框提亮，放開立刻回原狀
const SKILL_PRESS_SCALE := 0.94
const SKILL_PRESS_TINT := Color(1.25, 1.18, 1.05)


## 技能欄的範圍（左下四格）：左右到外框兩端，上面含技能名稱（格子上方 12–25），下面含按鍵字
static func skill_bar_rect(count: int = 4) -> Rect2:
	var first := skill_frame_rect(0)
	var last := skill_frame_rect(count - 1)
	var top := skill_slot_rect(0).position.y - SKILL_NAME_DY - SKILL_NAME_SIZE
	var bottom := minf(720.0, skill_key_baseline(0) + 2.0)
	return Rect2(first.position.x, top, last.end.x - first.position.x, bottom - top)


## 外框圖取哪一塊：左右各裁 SLOT_TRIM 欄
static func skill_frame_src(tex_size: Vector2 = SLOT_TEX_SIZE) -> Rect2:
	return Rect2(SLOT_TRIM, 0.0, tex_size.x - SLOT_TRIM * 2.0, tex_size.y)


## 第 i 格外框圖畫在哪：高 SKILL_FRAME_H，等比例縮小（不壓扁），中心和格子一樣
static func skill_frame_rect(i: int, tex_size: Vector2 = SLOT_TEX_SIZE) -> Rect2:
	var r := skill_slot_rect(i)
	var ss := skill_frame_src(tex_size).size * (SKILL_FRAME_H / tex_size.y)
	return Rect2(r.get_center() - ss / 2.0, ss)


## 第 i 格按鍵字的基線 y（外框下緣再往下 SKILL_KEY_DY）
static func skill_key_baseline(i: int) -> float:
	return skill_frame_rect(i).end.y + SKILL_KEY_DY


## 左上：燈籠徽章＋生命條＋燈火條。全部用美術圖（Issue #19：不再用程式畫的方塊、線、圓）
## Sprint 3 第三輪（美術總監 sprint3-art-round2 第三部分，遊戲總監覺得上下兩條像分開的零件）：
## 一個框、兩條槽。只畫一個 bar_long 框（1 倍：框的內空隙 22 px 剛好放「生命 12＋分隔線 2＋燈火 5」，上下各 1 px 縫），
## 燈火條自己的框（bar_short）不畫了；兩條共用一對菱形端飾，左右端點對齊（x 111–399），徽章接在左邊菱形上
const MEDALLION_CENTER := Vector2(58, 44)
const VITALS_GAP := Rect2(110, 32, 290, 22)
const HEALTH_BAR := Rect2(111, 33, 288, 12)
## 分隔線：bar_long 直段上橫桿最亮的兩列（原圖 y 9–10），1 倍一段段接
const VITALS_DIVIDER := Rect2(111, 46, 288, 2)
const DIVIDER_RAIL := Vector2(9, 2)
const DIVIDER_TINT := Color(0.9, 0.85, 0.78)
const ENERGY_BAR := Rect2(111, 49, 288, 5)
## 燈火滿了：只有分隔線和燈火條的底往這個顏色拉（sin 220 ms），框不亮，免得連生命條一起閃
const ENERGY_FULL_GLOW := Color(1.2, 1.1, 0.85)
## 量框圖不透明範圍時，透明度大於這個才算框（測試量框、技能外框有沒有重疊用）
const FRAME_ALPHA_MIN := 0.24
## 燈火每 20 一格（星火要 20）：填色在這些位置斷開一道細縫，代替以前畫的刻度線
const ENERGY_TICKS := [0.2, 0.4, 0.6, 0.8]
## 頭目血條 640×12，換階段的位置（60%、30%）同樣用填色斷開的細縫表示
const BOSS_BAR_W := 640.0
const BOSS_BAR_H := 12.0
const BOSS_TICKS := [0.3, 0.6]
const TICK_GAP := 2.0
## 長條框圖的切法（原圖像素，見 assets/ui/frames.json 的 gap／inner）：
## ends 左右收尾切在哪（收尾那一段原樣縮小）、straight 中段可以一段段接起來的直桿、deco 正中間的裝飾、
## rail 填色取用的上橫桿（y 起點、高度；只取全不透明的那幾列）
const BAR_ART := {
	"bar_long": {"ends": [60.0, 465.0], "straight": [60.0, 465.0], "deco": [], "rail": [9.0, 8.0]},
	"bar_short": {"ends": [40.0, 355.0], "straight": [40.0, 355.0], "deco": [], "rail": [6.0, 5.0]},
	"boss_frame": {"ends": [160.0, 666.0], "straight": [160.0, 310.0], "deco": [310.0, 516.0], "rail": [43.0, 9.0]},
}
## 條的染色：底（深）、延遲白條、填色上半（亮）、填色下半（深）
const TROUGH_TINT := Color(0.2, 0.19, 0.2, 0.9)
## 燈火條空的那一段：低亮度的赭黃底，刻度一樣斷開細縫（露出下面的深底），沒填色的地方也看得到每 20 一格（驗收 P3）
const ENERGY_EMPTY_TINT := Color(0.5, 0.42, 0.3, 0.9)
const TRAIL_TINT := Color(1.0, 0.97, 0.92, 0.85)
const HEALTH_TINTS := [Color(1.2, 0.62, 0.52), Color(1.1, 0.46, 0.42)]
const ENERGY_TINTS := [Color(1.15, 0.95, 0.6), Color(1.1, 0.8, 0.42)]
const BOSS_TINTS := [Color(1.1, 0.78, 0.58), Color(0.98, 0.6, 0.45)]
## 夜殼藍光：橫桿原本偏暖（藍色頻道只有紅色的六成）。第一輪 (0.7, 0.95, 1.4)、透明度 0.6–0.75 疊在赭紅填色上，
## CI 截圖量出來是偏灰的淡紫（頭目條平均約 128, 106, 100），看不出是藍。改成紅壓到 0.45、藍 1.3，透明度 0.85–0.95：
## 橫桿最亮那兩列約 (108, 167, 211)、其他列約 (43, 67, 83)，只有零星高光像素的藍色頻道碰到上限
const SHELL_TINT := Color(0.45, 0.85, 1.3)
const SHELL_ALPHA := 0.9
const SHELL_PULSE := 0.05
## 徽章裡燈籠的光：用特效圖 star_spark 的星芒中心那一塊（120×120 縮成 30×30）
const GLOW_FX := "star_spark"
const GLOW_SRC_HALF := 60.0
const GLOW_SIZE := 30.0
## 技能格的暗底：對話框面板圖中間的石板（和第七夜字幕底同一塊），160×160 縮成格子大小
const SLOT_BACK_SRC := Rect2(770, 160, 160, 160)
const SLOT_BACK_TINT := Color(0.5, 0.5, 0.55, 0.85)
## 冷卻中的技能圖示：整個調暗，從下往上恢復原色
const SKILL_DIM := Color(0.45, 0.45, 0.45, 0.85)


## 徽章裡燈籠的亮度：跟著燈火量；倒下燈熄時固定 0.55（PlayerDeath.MEDALLION_OUT）
static func medallion_lit(energy: float, out: bool) -> float:
	return PlayerDeath.MEDALLION_OUT if out else 0.55 + 0.45 * clampf(energy, 0.0, 1.0)


func _draw_vitals(c: Control, font: Font) -> void:
	var center := MEDALLION_CENTER
	var flicker := 0.9 + 0.1 * sin(_now / 130.0)
	if ui.has("medallion"):
		# 徽章圖：圓框中心在圖上 (100, 80)、半徑 64，縮一半；燈火少時燈籠變暗
		var tex: Texture2D = ui.medallion
		var k := 0.5
		var lit := medallion_lit(energy_ratio, lantern_out)
		c.draw_texture_rect(tex, Rect2(center - Vector2(100.0, 80.0) * k, tex.get_size() * k), false, Color(lit, lit, lit))
		# 燈籠的光：星芒圖，跟著燈火量變亮（燈熄了就不畫）
		var glow := medallion_glow(center + Vector2(0, 4))
		var fx := FxArt.texture(GLOW_FX)
		if fx != null and energy_ratio > 0.0 and not lantern_out:
			c.draw_texture_rect_region(fx, glow.dest, glow.src, Color(1.0, 0.85, 0.6, 0.35 * flicker * energy_ratio))
	# 一個框、兩條槽：生命條各層 → 分隔線 → 燈火條各層 → 框（只畫一次）→ 星辰圓章
	var layers := vitals_layers()
	var glow_tint := Color.WHITE
	if energy_ratio >= 0.999:
		glow_tint = Color.WHITE.lerp(ENERGY_FULL_GLOW, 0.5 + 0.5 * sin(_now / 220.0))
	_draw_bar_layers(c, "bar_long", layers.health, HEALTH_TINTS)
	if ui.has("bar_long"):
		for part in divider_parts():
			c.draw_texture_rect_region(ui.bar_long, part.dest, part.src, DIVIDER_TINT * glow_tint)
	_draw_bar_layers(c, "bar_long", layers.energy, ENERGY_TINTS, glow_tint)
	if ui.has("bar_long") and ui_meta.has("bar_long"):
		for part in vitals_frame_parts(ui_meta.bar_long):
			c.draw_texture_rect_region(ui.bar_long, part.dest, part.src)
	# 星辰被動：右邊菱形外的小圓章（美術部 star_charm.webp）。底是暗的整顆，集氣時由下往上亮起來，發動時整顆亮、微微閃
	if star_ratio >= 0.0 and ui.has("star_charm"):
		_draw_star_charm(c, STAR_CHARM_AT)
	for i in Parry.LUNAR_MAX:
		if ui.has("skill_star"):
			var on := i < lunar
			c.draw_texture_rect(ui.skill_star, lunar_rect(i), false, Color(1, 1, 1, 1.0) if on else Color(0.5, 0.5, 0.56, 0.8))
	var lunar_label_at := Vector2(lunar_rect(0).position.x - 34.0, lunar_rect(0).end.y - 4.0)
	c.draw_string_outline(font, lunar_label_at, "月華", HORIZONTAL_ALIGNMENT_RIGHT, 30.0, ABILITY_LABEL_SIZE, SKILL_TEXT_OUTLINE, SKILL_TEXT_OUTLINE_COLOR)
	c.draw_string(font, lunar_label_at, "月華", HORIZONTAL_ALIGNMENT_RIGHT, 30.0, ABILITY_LABEL_SIZE, Color(0.95, 0.9, 0.78, 0.95))
	if bellhearts > 0:
		var bell_text := "鈴心 %d／%d" % [bellhearts, bellheart_total]
		var bell_at := bellheart_label_at()
		c.draw_string_outline(font, bell_at, bell_text, HORIZONTAL_ALIGNMENT_LEFT, -1, ABILITY_LABEL_SIZE, SKILL_TEXT_OUTLINE, SKILL_TEXT_OUTLINE_COLOR)
		c.draw_string(font, bell_at, bell_text, HORIZONTAL_ALIGNMENT_LEFT, -1, ABILITY_LABEL_SIZE, Color(1.0, 0.86, 0.6, 0.95))
	# 拿到的旅程能力：有幾個畫幾個，依序排。有圖示的在這裡畫；影偶、星潛是暫代圓章（_stand_ins 節點，tick 時擺好位置）
	for badge in ability_badges():
		var key := "ability_" + String(badge.id)
		if badge.kind == "icon" and ui.has(key):
			c.draw_texture_rect(ui[key], badge.dest, false)
		var nm := ability_label(String(badge.id))
		if nm != "":
			var lp := ability_label_pos(badge.dest)
			c.draw_string_outline(font, lp, nm, HORIZONTAL_ALIGNMENT_CENTER, ABILITY_STEP, ABILITY_LABEL_SIZE, SKILL_TEXT_OUTLINE, SKILL_TEXT_OUTLINE_COLOR)
			c.draw_string(font, lp, nm, HORIZONTAL_ALIGNMENT_CENTER, ABILITY_STEP, ABILITY_LABEL_SIZE, Color(0.95, 0.9, 0.78, 0.95))


## 徽章燈光：star_spark 星芒中心的一塊（hot_spot）縮小畫在燈籠上（純計算，測試用）
static func medallion_glow(at: Vector2) -> Dictionary:
	var hot := FxArt.anchor(GLOW_FX, "hot_spot")
	return {"dest": Rect2(at - Vector2(GLOW_SIZE, GLOW_SIZE) / 2.0, Vector2(GLOW_SIZE, GLOW_SIZE)),
		"src": Rect2(hot - Vector2(GLOW_SRC_HALF, GLOW_SRC_HALF), Vector2(GLOW_SRC_HALF, GLOW_SRC_HALF) * 2.0)}


func _draw_star_charm(c: Control, sc: Vector2) -> void:
	var tex: Texture2D = ui.star_charm
	var k := STAR_CHARM_K
	var dest := Rect2(sc - STAR_CHARM_CENTER * k, STAR_CHARM_SIZE * k)
	if star_active:
		var pulse := 0.5 + 0.5 * sin(_now / 140.0)
		c.draw_texture_rect(tex, dest, false, Color(1, 1, 1).lerp(Color(1.25, 1.2, 1.1), pulse))
		return
	c.draw_texture_rect(tex, dest, false, Color(0.35, 0.35, 0.4))
	var r := clampf(star_ratio, 0.0, 1.0)
	if r <= 0.0:
		return
	var src_h := STAR_CHARM_SIZE.y * r
	c.draw_texture_rect_region(tex, Rect2(dest.position.x, dest.end.y - dest.size.y * r, dest.size.x, dest.size.y * r),
		Rect2(0, STAR_CHARM_SIZE.y - src_h, STAR_CHARM_SIZE.x, src_h))


## 一條長條要畫的各層，由下往上（純計算，畫圖和測試共用）：[{"layer", "parts"}]
## - trough：整條深底
## - empty（empty_ticks 時，燈火條）：value–1 那一段低亮度底，刻度斷開細縫，空的那段也看得到刻度
## - trail：延遲白條（value–trail）
## - fill：填色（0–value）
## - shell（夜殼還在時）：同一段填色再疊一層藍
## 數值先夾在 0–1，trail 不會小於 value
static func bar_layers(key: String, r: Rect2, value: float, trail: float, ticks: Array, empty_ticks: bool = false, shell: bool = false) -> Array:
	var v := clampf(value, 0.0, 1.0)
	var t := clampf(trail, v, 1.0)
	var out: Array = [{"layer": "trough", "parts": fill_parts(key, r, 0.0, 1.0, [])}]
	if empty_ticks and v < 1.0:
		out.append({"layer": "empty", "parts": fill_parts(key, r, v, 1.0, ticks)})
	if t > v:
		out.append({"layer": "trail", "parts": fill_parts(key, r, v, t, ticks)})
	if v > 0.0:
		var fill := fill_parts(key, r, 0.0, v, ticks)
		out.append({"layer": "fill", "parts": fill})
		if shell:
			out.append({"layer": "shell", "parts": fill})
	return out


## 這一格左上兩條要畫的層：生命（數值 health_ratio、白條 _health_trail）、燈火（energy_ratio，空段有刻度）。
## 兩條都取 bar_long 的上橫桿染色（燈火條不再用 bar_short）
func vitals_layers() -> Dictionary:
	return {
		"health": bar_layers("bar_long", HEALTH_BAR, health_ratio, _health_trail, []),
		"energy": bar_layers("bar_long", ENERGY_BAR, energy_ratio, energy_ratio, ENERGY_TICKS, true),
	}


## 左上整組唯一的框：bar_long 套在 VITALS_GAP 上（k = 22 / 22 = 1，不放大）
static func vitals_frame_parts(meta: Dictionary) -> Array:
	return frame_parts("bar_long", meta, VITALS_GAP)


## 生命條和燈火條之間的分隔線：bar_long 上橫桿最亮的兩列，1 倍一段段接（純計算，測試用）
static func divider_parts() -> Array:
	return fill_parts("bar_long", VITALS_DIVIDER, 0.0, 1.0, [], DIVIDER_RAIL)


## 這一格頭目條要畫的層（boss_ratio、_boss_trail、夜殼 boss_shell）
func boss_layers() -> Array:
	return bar_layers("boss_frame", boss_bar_rect(), boss_ratio, _boss_trail, [Night.STONE_GATE_BOSS.phase_three_at, Night.STONE_GATE_BOSS.phase_two_at], false, boss_shell)


## 一條長條：各層都取框圖上橫桿的直段染色（1 倍、不拉長，長了就一段段接），最後套上框
func _draw_layers(c: Control, key: String, r: Rect2, layers: Array, tints: Array, frame_tint: Color = Color.WHITE) -> void:
	if not ui.has(key) or not ui_meta.has(key):
		return
	_draw_bar_layers(c, key, layers, tints)
	for part in frame_parts(key, ui_meta[key], r.grow(2.0)):
		c.draw_texture_rect_region(ui[key], part.dest, part.src, frame_tint)


## 長條的各層（不含框）。base_tint 乘在深底和空段上（燈火滿了的微光）
func _draw_bar_layers(c: Control, key: String, layers: Array, tints: Array, base_tint: Color = Color.WHITE) -> void:
	if not ui.has(key):
		return
	var tex: Texture2D = ui[key]
	for layer: Dictionary in layers:
		var kind := String(layer.layer)
		for part in layer.parts:
			var tint := TROUGH_TINT * base_tint
			match kind:
				"empty":
					tint = ENERGY_EMPTY_TINT * base_tint
				"trail":
					tint = TRAIL_TINT
				"fill":
					tint = tints[0] if int(part.row) == 0 else tints[1]
				"shell":
					tint = Color(SHELL_TINT, SHELL_ALPHA + SHELL_PULSE * sin(_now / 200.0))
			c.draw_texture_rect_region(tex, part.dest, part.src, tint)


## 填色各段（純計算，畫圖和測試用）：條的 from–to 那一段，在 ticks 的位置斷開 TICK_GAP 的細縫。
## 取圖是框圖上橫桿（rail）的直段，1 倍：條比橫桿高就上下疊幾條（每條不比橫桿高）、比直段長就一段段接。
## 每段 {"dest", "src", "row"}（row 0 是最上面那條）
## rail 給了（y, 高）就改取那幾列（分隔線用 bar_long 最亮的兩列）
static func fill_parts(key: String, r: Rect2, from: float, to: float, ticks: Array, rail: Vector2 = Vector2(-1, -1)) -> Array:
	var art: Dictionary = BAR_ART[key]
	var rail_y := float(art.rail[0]) if rail.x < 0.0 else rail.x
	var rail_h := float(art.rail[1]) if rail.x < 0.0 else rail.y
	var s0 := float(art.straight[0])
	var seg_w := float(art.straight[1]) - s0
	var out: Array = []
	var a := r.position.x + r.size.x * clampf(from, 0.0, 1.0)
	var b := r.position.x + r.size.x * clampf(to, 0.0, 1.0)
	if b - a <= 0.01:
		return out
	# 在刻度的位置斷開
	var spans: Array = [[a, b]]
	for t: float in ticks:
		var tx := r.position.x + r.size.x * t
		var next: Array = []
		for span: Array in spans:
			var lo: float = span[0]
			var hi: float = span[1]
			if tx <= lo or tx >= hi:
				next.append(span)
				continue
			if tx - TICK_GAP / 2.0 - lo > 0.01:
				next.append([lo, tx - TICK_GAP / 2.0])
			if hi - (tx + TICK_GAP / 2.0) > 0.01:
				next.append([tx + TICK_GAP / 2.0, hi])
		spans = next
	var rows := int(ceil(r.size.y / rail_h - 0.001))
	var row_h := r.size.y / rows
	for span: Array in spans:
		var x: float = span[0]
		var end: float = span[1]
		while end - x > 0.01:
			# 取圖跟著條上的位置走（同一個位置永遠取同一段），一段最長 seg_w
			var local := x - r.position.x
			var tile := floorf(local / seg_w + 0.0001)
			var w := minf(end, r.position.x + (tile + 1.0) * seg_w) - x
			var sx := s0 + (local - tile * seg_w)
			for i in rows:
				out.append({"dest": Rect2(x, r.position.y + i * row_h, w, row_h), "src": Rect2(sx, rail_y, w, row_h), "row": i})
			x += w
	return out


## 長條框各段（純計算，畫圖和測試用）：上下兩條橫桿之間（gap）對齊 inner 的高度，倍率 k ≤ 1。
## 左右收尾、正中間的裝飾照 k 原樣縮小；中間空下來的地方用直桿一段段接（每段照 k，不拉長）。每段 {"dest", "src"}
static func frame_parts(key: String, meta: Dictionary, inner: Rect2) -> Array:
	var art: Dictionary = BAR_ART[key]
	var g0 := float(meta.gap[0])
	var g1 := float(meta.gap[1])
	var x0 := float(meta.inner[0])
	var x1 := float(meta.inner[1])
	var w := float(meta.w)
	var h := float(meta.h)
	var k := inner.size.y / (g1 - g0)
	var top := inner.position.y - g0 * k
	var dh := h * k
	var left_end := float(art.ends[0])
	var right_end := float(art.ends[1])
	var out: Array = []
	var lx := inner.position.x - x0 * k
	var rx := inner.end.x - (x1 - right_end) * k
	out.append({"dest": Rect2(lx, top, left_end * k, dh), "src": Rect2(0, 0, left_end, h)})
	out.append({"dest": Rect2(rx, top, (w - right_end) * k, dh), "src": Rect2(right_end, 0, w - right_end, h)})
	var spans: Array = []
	var a := lx + left_end * k
	var deco: Array = art.deco
	if deco.is_empty():
		spans.append([a, rx])
	else:
		var d0 := float(deco[0])
		var dw := (float(deco[1]) - d0) * k
		var dx := inner.get_center().x - dw / 2.0
		out.append({"dest": Rect2(dx, top, dw, dh), "src": Rect2(d0, 0, float(deco[1]) - d0, h)})
		spans.append([a, dx])
		spans.append([dx + dw, rx])
	var s0 := float(art.straight[0])
	var seg := (float(art.straight[1]) - s0) * k
	for span: Array in spans:
		var x: float = span[0]
		var end: float = span[1]
		while end - x > 0.01:
			var tw := minf(seg, end - x)
			out.append({"dest": Rect2(x, top, tw, dh), "src": Rect2(s0, 0, tw / k, h)})
			x += tw
	return out


## 技能格的位置（第 i 格）
static func skill_slot_rect(i: int) -> Rect2:
	return Rect2(24.0 + i * (SKILL_SIZE + SKILL_GAP), 720.0 - SKILL_SIZE - SKILL_BOTTOM, SKILL_SIZE, SKILL_SIZE)


## 按著的那一格：圖示以格子中心縮小（不按就原尺寸）
static func skill_press_rect(r: Rect2, pressed: bool) -> Rect2:
	if not pressed:
		return r
	var sz := r.size * SKILL_PRESS_SCALE
	return Rect2(r.get_center() - sz / 2.0, sz)


## 這一格現在是不是被按著（鍵盤、手把或點技能欄都算）
static func skill_is_pressed(icon: String) -> bool:
	var action := skill_action_for(icon)
	return action != "" and InputMap.has_action(action) and Input.is_action_pressed(action)


## 技能圖示：冷卻中整個調暗，再把下面 (1 − cd) 那一段用原色畫回去（從下往上恢復）。
## 回傳 {"dim": 是否先畫暗的整張, "bright": {"dest", "src"} 或空}（純計算，測試用）
static func skill_icon_parts(icon_rect: Rect2, tex_size: Vector2, cd: float, usable: bool) -> Dictionary:
	var lit := 0.0 if not usable else 1.0 - clampf(cd, 0.0, 1.0)
	var out := {"dim": lit < 1.0, "bright": {}}
	if lit > 0.0:
		out["bright"] = {"dest": Rect2(icon_rect.position.x, icon_rect.end.y - icon_rect.size.y * lit, icon_rect.size.x, icon_rect.size.y * lit),
			"src": Rect2(0, tex_size.y * (1.0 - lit), tex_size.x, tex_size.y * lit)}
	return out


## 左下：技能欄，顯示按鍵、冷卻和燈火夠不夠
func _draw_skills(c: Control, font: Font) -> void:
	var size := SKILL_SIZE
	for i in skills.size():
		var skill: Dictionary = skills[i]
		var r := skill_slot_rect(i)
		var usable: bool = skill.get("usable", true)
		var cd: float = clampf(float(skill.get("cd", 0.0)), 0.0, 1.0)
		# 暗底：石板圖
		if ui.has("panel"):
			c.draw_texture_rect_region(ui.panel, r, SLOT_BACK_SRC, SLOT_BACK_TINT)
		var icon_key := "skill_" + String(skill.get("icon", ""))
		var pressed := skill_is_pressed(String(skill.get("icon", "")))
		if ui.has(icon_key):
			var tex: Texture2D = ui[icon_key]
			var ir := skill_press_rect(r.grow(-2.0), pressed)
			var parts := skill_icon_parts(ir, tex.get_size(), cd, usable)
			if parts.dim:
				c.draw_texture_rect(tex, ir, false, SKILL_DIM)
			if not parts.bright.is_empty():
				c.draw_texture_rect_region(tex, parts.bright.dest, parts.bright.src)
		if ui.has("slot"):
			var slot: Texture2D = ui.slot
			# 外框等比例縮小（高對齊格子往外 7），不壓扁
			c.draw_texture_rect_region(slot, skill_frame_rect(i, slot.get_size()), skill_frame_src(slot.get_size()), (SKILL_PRESS_TINT if pressed else Color.WHITE) if usable else Color(0.6, 0.55, 0.5))
		# 按鍵字在外框下面置中，不蓋圖示；觸控模式改用螢幕按鈕上的圖示
		if not touch_mode:
			var kp := Vector2(r.position.x - 8.0, skill_key_baseline(i))
			var key := String(skill.get("key", ""))
			c.draw_string_outline(font, kp, key, HORIZONTAL_ALIGNMENT_CENTER, size + 16.0, SKILL_KEY_SIZE, SKILL_TEXT_OUTLINE, SKILL_TEXT_OUTLINE_COLOR)
			c.draw_string(font, kp, key, HORIZONTAL_ALIGNMENT_CENTER, size + 16.0, SKILL_KEY_SIZE, Color(0.97, 0.93, 0.84))
		var np := Vector2(r.position.x - 8.0, r.position.y - SKILL_NAME_DY)
		var nm := String(skill.get("name", ""))
		c.draw_string_outline(font, np, nm, HORIZONTAL_ALIGNMENT_CENTER, size + 16.0, SKILL_NAME_SIZE, SKILL_TEXT_OUTLINE, SKILL_TEXT_OUTLINE_COLOR)
		c.draw_string(font, np, nm, HORIZONTAL_ALIGNMENT_CENTER, size + 16.0, SKILL_NAME_SIZE, Color(0.95, 0.9, 0.78))


## 燈靈靠齒輪左側；冷卻沿用技能圖由下往上回亮，暖燈蓄力時也顯示進度。
func _draw_spirit(c: Control) -> void:
	var spec := spirit_kit.current()
	var charges: int = spirit_kit.remaining[spec.id]
	var cd: float = (spirit_kit.ready_at[spec.id] - _now) / spec.cooldown_ms
	if spirit_kit.channel_end >= 0.0:
		cd = (spirit_kit.channel_end - _now) / spec.channel_ms
	var icon := MenuArt.load_path(spec.icon)
	var r := Rect2(946, 19, 54, 54)
	var parts := skill_icon_parts(r, icon.get_size(), cd, charges > 0)
	if parts.dim:
		c.draw_texture_rect(icon, r, false, SKILL_DIM)
	if not parts.bright.is_empty():
		c.draw_texture_rect_region(icon, parts.bright.dest, parts.bright.src)
	var label := "%s   %d / %d" % [spec.name, charges, spec.charges]
	MenuArt.text(c, Vector2(1014, 33), label, 21, Color(1, 0.9, 0.69), -1)
	var keys := "Q 切換   F 使用"
	if touch_mode:
		keys = "換 切換   靈 使用"
	elif not Input.get_connected_joypads().is_empty():
		keys = "↑ 切換   RB 使用"
	MenuArt.text(c, Vector2(1014, 62), keys, 15, Color(0.84, 0.86, 0.82), -1)


## 頭目血條的位置（底部中間）
static func boss_bar_rect() -> Rect2:
	return Rect2((1280.0 - BOSS_BAR_W) / 2.0, BOSS_BAR_Y, BOSS_BAR_W, BOSS_BAR_H)


## 底部中間：頭目名字和血條，有外框、延遲白條、夜殼的藍光（藍光也是同一段橫桿染藍）
func _draw_boss_bar(c: Control, font: Font) -> void:
	var r := boss_bar_rect()
	_draw_layers(c, "boss_frame", r, boss_layers(), BOSS_TINTS)
	c.draw_string(font, Vector2(r.position.x, r.position.y - 34), boss_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Color(0.97, 0.92, 0.82))


## ---- 技能欄可以用滑鼠點（Kai 12/19）：點一下等於按那顆鍵，按住舉燈也照樣按住 ----
const SKILL_ACTIONS := {"claw": "attack", "star": "starfire", "dash": "dash", "lantern": "raise_lantern"}
var _skill_hits: Array = []
var _skill_down := ""


## 技能圖示對應的輸入動作（沒有的回傳 ""）
static func skill_action_for(icon: String) -> String:
	return String(SKILL_ACTIONS.get(icon, ""))


func _make_skill_hits() -> void:
	for i in SKILL_ACTIONS.size():
		var hit := Control.new()
		var r := skill_frame_rect(i)
		hit.position = r.position
		hit.size = r.size
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		hit.focus_mode = Control.FOCUS_NONE
		hit.gui_input.connect(_on_skill_input.bind(i))
		hit.mouse_exited.connect(_release_skill)
		add_child(hit)
		_skill_hits.append(hit)


func _on_skill_input(event: InputEvent, i: int) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	# 觸控模擬出來的滑鼠不算（觸控有自己的按鈕）
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event.pressed:
		if i < skills.size():
			var action := skill_action_for(String((skills[i] as Dictionary).get("icon", "")))
			if action != "" and InputMap.has_action(action):
				_release_skill()
				_skill_down = action
				Input.action_press(action)
	else:
		_release_skill()
	_skill_hits[i].accept_event()


func _release_skill() -> void:
	if _skill_down != "":
		Input.action_release(_skill_down)
		_skill_down = ""
