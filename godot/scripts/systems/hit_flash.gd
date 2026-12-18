class_name HitFlash
extends RefCounted
## 受擊閃光：被打中那一下整隻往暖白色混過去，再退回原色（美術總監 Sprint 1 P3：之前整隻染成正紅，跑出色盤）。
## 用一個小 shader 把顏色往 FLASH_COLOR 混，不改透明度，所以剪影不變、白色頭目也看得出閃。

## 暖白（偏一點點黃，和燈火同色系）
const FLASH_COLOR := Color(1.0, 0.94, 0.82)
## 閃最亮時混多少：不整隻變成純白，還看得到原本的筆觸。
## Sprint 1 QA 複驗 P3：0.6 打在淺色頭目（第三、六、七夜）上幾乎整隻洗白，降到 0.35
const PEAK := 0.35
## 閃光長度（和各處的 hit_flash_until／flash_until 一樣是 90 毫秒）
const MS := 90.0

const _CODE := """
shader_type canvas_item;
uniform vec4 flash_color : source_color = vec4(1.0, 0.94, 0.82, 1.0);
uniform float amount = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, amount);
}
"""

static var _shader: Shader


## 每個受擊的圖各自一份材質（amount 各自不同），shader 共用
static func material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = _CODE
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("flash_color", FLASH_COLOR)
	mat.set_shader_parameter("amount", 0.0)
	return mat


## 閃光強度：until 前 MS 毫秒內從 PEAK 線性退到 0
## peak／ms 不給就是預設 0.35／90；打擊感（HitFeel）各事件給自己的值，峰值一律夾在 0.40（光敏安全）
static func amount(now: float, until: float, peak: float = PEAK, ms: float = MS) -> float:
	if now >= until or ms <= 0.0:
		return 0.0
	# 設定「受擊閃爍」只減弱被打中的閃光；敵人出招前的預警（EnemyRhythm.tell_flash）不經過這裡，不受影響
	return minf(peak, 0.40) * GameSettings.flash_k() * clampf((until - now) / ms, 0.0, 1.0)


static func set_amount(item: CanvasItem, value: float) -> void:
	var mat := item.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("amount", value)
