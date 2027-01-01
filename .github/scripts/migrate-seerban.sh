#!/usr/bin/env bash
set -euo pipefail
ROOT="$GITHUB_WORKSPACE"
test -d "$ROOT/.git"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git clone --depth 1 --branch main https://github.com/Seerban/godot-vehicle.git "$TMP/upstream"
UPSTREAM_SHA="$(git -C "$TMP/upstream" rev-parse HEAD)"
export UPSTREAM_SHA
grep -Fq 'config/features=PackedStringArray("4.6", "Forward Plus")' "$TMP/upstream/project.godot"

find "$ROOT" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf -- {} +
find "$TMP/upstream" -mindepth 1 -maxdepth 1 ! -name .git -exec cp -a {} "$ROOT/" \;

# Remove source-only archives and authoring files, not imported runtime assets.
find "$ROOT/Material/Assets" -type f -name '*.zip' -delete
find "$ROOT/Models" -type f -name '*.blend' -delete
find "$ROOT" -type f \( -name '*.zip.import' -o -name '*.blend.import' \) -delete

# Retain runtime libraries for Android ARM32/ARM64 and Linux x86_64 CI only.
find "$ROOT/addons/terrain_3d/bin" -type f \
  ! -name 'libterrain.android.debug.arm32.so' \
  ! -name 'libterrain.android.debug.arm64.so' \
  ! -name 'libterrain.android.release.arm32.so' \
  ! -name 'libterrain.android.release.arm64.so' \
  ! -name 'libterrain.linux.debug.x86_64.so' \
  ! -name 'libterrain.linux.release.x86_64.so' -delete
find "$ROOT/addons/terrain_3d/bin" -depth -type d -empty -delete

python3 <<'PY'
from pathlib import Path
import os, re
root = Path(os.environ["GITHUB_WORKSPACE"])
project = root / "project.godot"
text = project.read_text(encoding="utf-8")

def section(src, name, replacement):
    p = re.compile(rf"(?ms)^\[{re.escape(name)}\][ \t]*\n.*?(?=^\[|\Z)")
    m = p.search(src)
    if m:
        return src[:m.start()] + replacement.rstrip() + "\n\n" + src[m.end():].lstrip("\n")
    return src.rstrip() + "\n\n" + replacement.rstrip() + "\n"

text = re.sub(r"(?ms)^\[editor_plugins\][ \t]*\n.*?(?=^\[|\Z)", "", text)
text = text.replace('config/name="3d-vehicle"', 'config/name="World Vehicles 3D"')
text = text.replace('config/features=PackedStringArray("4.6", "Forward Plus")',
                    'config/features=PackedStringArray("4.6", "GL Compatibility")')
text = section(text, "display", '''[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=0
window/energy_saving/keep_screen_on=true''')
text = section(text, "input_devices", '''[input_devices]
pointing/emulate_touch_from_mouse=true
pointing/emulate_mouse_from_touch=true''')

def key(k, u):
    return ('Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"",'
            '"device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,'
            '"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,'
            f'"physical_keycode":{k},"key_label":0,"unicode":{u},'
            '"location":0,"echo":false,"script":null)')
if "\nreverse={" not in text:
    actions = ('reverse={\n"deadzone": 0.2,\n"events": [' + key(82,114) + ']\n}\n\n'
               'handbrake={\n"deadzone": 0.2,\n"events": [' + key(32,32) + ']\n}\n')
    if "\n[layer_names]" not in text:
        raise SystemExit("Missing [layer_names] section")
    text = text.replace("\n[layer_names]", "\n" + actions + "\n[layer_names]", 1)

text = section(text, "rendering", '''[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
anti_aliasing/quality/msaa_3d=0
anti_aliasing/quality/msaa_2d=0
anti_aliasing/quality/screen_space_aa=0
scaling_3d/scale=1.0
textures/canvas_textures/default_texture_filter=3
textures/default_filters/use_nearest_mipmap_filter=true''')
project.write_text(text.rstrip() + "\n", encoding="utf-8")

scene_path = root / "Scenes/main.tscn"
scene = scene_path.read_text(encoding="utf-8")
main_line = '[ext_resource type="Script" uid="uid://65clsmi11gv5" path="res://Scripts/main.gd" id="1_6bp64"]'
hud_line = '[ext_resource type="Script" path="res://Scripts/ui/mobile_hud.gd" id="12_mobile"]'
if hud_line not in scene:
    if main_line not in scene: raise SystemExit("Main scene script resource not found")
    scene = scene.replace(main_line, main_line + "\n" + hud_line, 1)
if '[node name="MobileHUD" type="CanvasLayer" parent="."]' not in scene:
    scene = scene.rstrip() + '''

[node name="MobileHUD" type="CanvasLayer" parent="."]
layer = 50
script = ExtResource("12_mobile")

[node name="Controls" type="Control" parent="MobileHUD"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
'''
scene_path.write_text(scene, encoding="utf-8")

ext = root / "addons/terrain_3d/terrain.gdextension"
s = ext.read_text(encoding="utf-8")
a = 'android.debug.arm64 = "res://addons/terrain_3d/bin/libterrain.android.debug.arm64.so"'
b = 'android.release.arm64 = "res://addons/terrain_3d/bin/libterrain.android.release.arm64.so"'
if "android.debug.arm32" not in s:
    s = s.replace(a, 'android.debug.arm32 = "res://addons/terrain_3d/bin/libterrain.android.debug.arm32.so"\n' + a, 1)
if "android.release.arm32" not in s:
    s = s.replace(b, 'android.release.arm32 = "res://addons/terrain_3d/bin/libterrain.android.release.arm32.so"\n' + b, 1)
ext.write_text(s, encoding="utf-8")

readme = root / "README.md"
old = readme.read_text(encoding="utf-8")
if not old.startswith("# World Vehicles 3D"):
    prefix = f'''# World Vehicles 3D

Based on Seerban/godot-vehicle (https://github.com/Seerban/godot-vehicle)
by Serban Andrei. Upstream source revision: {os.environ["UPSTREAM_SHA"]}.
The upstream MIT license is retained in LICENSE; Terrain3D's license is retained
with the addon.

Android adaptations: landscape orientation, GL Compatibility rendering, a
scene-owned multi-touch driving HUD, and a Godot 4.6 Android debug APK workflow.

Mobile controls: LEFT / RIGHT, GAS, BRAKE / REV, HANDBRAKE.
Quick actions: GARAGE, MAP (minimap), CAMERA, RESET.

---

'''
    readme.write_text(prefix + old, encoding="utf-8")

ignore = root / ".gitignore"
ig = ignore.read_text(encoding="utf-8")
if "/build/" not in ig:
    ignore.write_text(ig.rstrip() + "\n\n/build/\n", encoding="utf-8")
PY

cat > "$ROOT/Scripts/ui/mobile_hud.gd" <<'GDSCRIPT'
extends CanvasLayer

var _controls: Control
var _buttons: Array[Button] = []
var _touch_index: Dictionary = {}
var _pressed_action_counts: Dictionary = {}
var _mouse_active := false

const BUTTON_NORMAL := Color(0.025, 0.055, 0.085, 0.82)
const BUTTON_PRESSED := Color(0.08, 0.28, 0.38, 0.96)
const BUTTON_BORDER := Color(0.38, 0.72, 0.88, 0.92)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_controls = $Controls
	_build_controls()


func _process(_delta: float) -> void:
	var should_show := _should_show_hud()
	if visible != should_show:
		visible = should_show
		if not visible:
			_clear_all_touches()


func _should_show_hud() -> bool:
	if not is_instance_valid(global.player_car) or not is_instance_valid(global.ui_manager):
		return false
	var menu: Node = global.ui_manager.get_node_or_null("Menu")
	var garage: Node = global.ui_manager.get_node_or_null("Autoshop")
	if menu != null and menu.visible:
		return false
	if garage != null and garage.visible:
		return false
	return not global.player_in_autoshop


func _build_controls() -> void:
	_add_button("STEER_LEFT", "LEFT", 0.0, 1.0, 16.0, -108.0, 116.0, 92.0, ["left"])
	_add_button("STEER_RIGHT", "RIGHT", 0.0, 1.0, 140.0, -108.0, 116.0, 92.0, ["right"])
	_add_button("GAS", "GAS", 1.0, 1.0, -352.0, -108.0, 106.0, 92.0, ["forward"])
	_add_button("BRAKE_REV", "BRAKE\n/ REV", 1.0, 1.0, -238.0, -108.0, 106.0, 92.0, ["backward", "reverse"])
	_add_button("HANDBRAKE", "HAND\nBRAKE", 1.0, 1.0, -124.0, -108.0, 106.0, 92.0, ["handbrake"])
	_add_button("GARAGE", "GARAGE", 1.0, 0.0, -366.0, 12.0, 82.0, 48.0, [], "garage")
	_add_button("MAP", "MAP", 1.0, 0.0, -276.0, 12.0, 82.0, 48.0, [], "map")
	_add_button("CAMERA", "CAM", 1.0, 0.0, -186.0, 12.0, 82.0, 48.0, [], "camera")
	_add_button("RESET", "RESET", 1.0, 0.0, -96.0, 12.0, 82.0, 48.0, [], "reset")


func _add_button(node_name: String, label: String, ax: float, ay: float,
		left: float, top: float, width: float, height: float,
		actions: Array, utility: String = "") -> void:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.anchor_left = ax
	button.anchor_right = ax
	button.anchor_top = ay
	button.anchor_bottom = ay
	button.offset_left = left
	button.offset_top = top
	button.offset_right = left + width
	button.offset_bottom = top + height
	button.set_meta("actions", actions)
	button.set_meta("utility", utility)
	button.add_theme_font_size_override("font_size", 15 if width < 110.0 else 17)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = BUTTON_NORMAL
	normal.border_color = BUTTON_BORDER
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 4.0
	normal.content_margin_right = 4.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.055, 0.15, 0.21, 0.94)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = BUTTON_PRESSED
	pressed.border_color = Color(0.68, 0.9, 1.0, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)

	_controls.add_child(button)
	_buttons.append(button)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _begin_touch(touch.index, touch.position):
				get_viewport().set_input_as_handled()
		elif _end_touch(touch.index):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_active = _begin_touch(-1, event.position)
			if _mouse_active:
				get_viewport().set_input_as_handled()
		elif _mouse_active:
			_end_touch(-1)
			_mouse_active = false
			get_viewport().set_input_as_handled()


func _begin_touch(touch_id: int, position: Vector2) -> bool:
	if _touch_index.has(touch_id):
		return false
	for button in _buttons:
		if not button.is_visible_in_tree() or not button.get_global_rect().has_point(position):
			continue
		var actions: Array = button.get_meta("actions", [])
		var utility := String(button.get_meta("utility", ""))
		_touch_index[touch_id] = {"button": button, "actions": actions.duplicate()}
		button.modulate = Color(0.8, 0.94, 1.0, 1.0)
		for action in actions:
			_hold_action(String(action))
		if not utility.is_empty():
			call_deferred("_activate_utility", utility)
		return true
	return false


func _end_touch(touch_id: int) -> bool:
	if not _touch_index.has(touch_id):
		return false
	var info: Dictionary = _touch_index[touch_id]
	_touch_index.erase(touch_id)
	for action in info.get("actions", []):
		_release_action(String(action))
	var button: Button = info.get("button")
	if is_instance_valid(button):
		button.modulate = Color.WHITE
	return true


func _hold_action(action: String) -> void:
	var count := int(_pressed_action_counts.get(action, 0))
	_pressed_action_counts[action] = count + 1
	if count == 0:
		Input.action_press(action)


func _release_action(action: String) -> void:
	var count := int(_pressed_action_counts.get(action, 0)) - 1
	if count <= 0:
		_pressed_action_counts.erase(action)
		Input.action_release(action)
	else:
		_pressed_action_counts[action] = count


func _clear_all_touches() -> void:
	for action in _pressed_action_counts.keys():
		Input.action_release(String(action))
	_pressed_action_counts.clear()
	_touch_index.clear()
	_mouse_active = false
	for button in _buttons:
		if is_instance_valid(button):
			button.modulate = Color.WHITE


func _activate_utility(utility: String) -> void:
	match utility:
		"garage":
			if is_instance_valid(global.ui_manager):
				var popup: Node = global.ui_manager.get_node_or_null("AutoshopPopup")
				if popup != null:
					popup.call_deferred("enter_garage")
		"map":
			if is_instance_valid(global.minimap):
				global.minimap.visible = not global.minimap.visible
		"camera":
			if is_instance_valid(global.camera):
				global.camera.cycle_view()
		"reset":
			call_deferred("_request_reset")


func _request_reset() -> void:
	if not is_instance_valid(global.player_car):
		return
	if global.player_car.controller is PlayerController:
		global.player_car.controller.reset_cooldown = 0.0
	Input.action_press("respawn")
	await get_tree().physics_frame
	Input.action_release("respawn")
GDSCRIPT

python3 - "$ROOT/Scripts/controller/PlayerController.gd" "$ROOT/Scripts/vehicle/Vehicle.gd" "$ROOT/Scripts/vehicle/CameraHandler.gd" "$ROOT/Scripts/ui/autoshop_popup.gd" <<'PY'
from pathlib import Path
import sys
p_player, p_vehicle, p_camera, p_popup = map(Path, sys.argv[1:])

s = p_player.read_text()
old = 'var brake = int( Input.is_action_pressed("backward") )'
new = 'var reverse_throttle := Input.is_action_pressed("reverse") and Input.is_action_pressed("forward")\n\tvar brake = int(Input.is_action_pressed("backward") and not reverse_throttle)'
if old not in s: raise SystemExit("PlayerController brake line not found")
s = s.replace(old, new, 1)
old = 'var reversing := 1 - 2 * int(Input.is_key_pressed(KEY_R))'
new = 'var reversing := 1 - 2 * int(Input.is_action_pressed("reverse") or Input.is_key_pressed(KEY_R))'
if old not in s: raise SystemExit("PlayerController reverse line not found")
p_player.write_text(s.replace(old, new, 1))

s = p_vehicle.read_text()
old = '''\tfor axle in axles:
\t\tfor w in axle.get_children():
\t\t\t# account for rear-front bias
\t\t\tif axle.is_rear():
\t\t\t\tw.brake_power = x + x * components.brakes.bias
\t\t\telse:
\t\t\t\tw.brake_power = x - x * components.brakes.bias
\t\t\t
\t\t\tw.brake_power *= components.get_brake_power()'''
new = '''\tfor axle in axles:
\t\tfor w in axle.get_children():
\t\t\tvar brake_input := x
\t\t\tif controller is PlayerController and axle.is_rear() and Input.is_action_pressed("handbrake"):
\t\t\t\tbrake_input = 1.0
\t\t\t# account for rear-front bias
\t\t\tif axle.is_rear():
\t\t\t\tw.brake_power = brake_input + brake_input * components.brakes.bias
\t\t\telse:
\t\t\t\tw.brake_power = brake_input - brake_input * components.brakes.bias
\t\t\t
\t\t\tw.brake_power *= components.get_brake_power()'''
if old not in s: raise SystemExit("Vehicle.set_braking block not found")
p_vehicle.write_text(s.replace(old, new, 1))

s = p_camera.read_text()
if "var _mobile_camera_view" not in s:
    s = s.replace("var cam : Camera3D\n", "var cam : Camera3D\nvar _mobile_camera_view := 0\n", 1)
    s += '''

func cycle_view() -> void:
\t_mobile_camera_view = (_mobile_camera_view + 1) % 3
\tmatch _mobile_camera_view:
\t\t0:
\t\t\tcam_default_offset = 5.0
\t\t\tcam_default_fov = 75.0
\t\t1:
\t\t\tcam_default_offset = 8.0
\t\t\tcam_default_fov = 80.0
\t\t2:
\t\t\tcam_default_offset = 12.0
\t\t\tcam_default_fov = 85.0
\tif is_instance_valid(cam):
\t\tcam.position.x = cam_default_offset
\t\tcam.v_offset = cam_default_height_offset
'''
s = s.replace("Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)",
              'if OS.get_name() != "Android":\n\t\tInput.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)', 1)
p_camera.write_text(s)

popup = '''extends Control

func popup() -> void:
\tif not is_instance_valid(global.player_car):
\t\treturn
\tset_physics_process(true)
\tvisible = true
\tglobal.spawn_position = global.player_car.global_position


func _ready() -> void:
\tset_physics_process(false)
\tposition.y = -get_rect().size.y
\tvisible = false


func _physics_process(_delta: float) -> void:
\tif not visible:
\t\tset_physics_process(false)
\t\treturn
\tposition.y = lerp(position.y, 0.0, 0.05)
\tif Input.is_action_just_pressed("interact"):
\t\tawait enter_garage()


func enter_garage() -> void:
\tif not is_instance_valid(global.player_car) or global.player_in_autoshop:
\t\treturn
\tset_physics_process(false)
\tglobal.spawn_position = global.player_car.global_position
\tawait global.ui_manager.enable_black()
\tglobal.ui_manager.autoshop_ui.update_default_stats()
\tglobal.player_in_autoshop = true
\tglobal.player_car.global_position = global.autoshop.get_node("Spawnpos").global_position
\tglobal.player_car.linear_velocity = Vector3.ZERO
\tglobal.player_car.angular_velocity = Vector3.ZERO
\tglobal.player_car.look_at(global.autoshop.get_node("LookAt").global_position)
\tglobal.player_car.disable()
\tglobal.camera.reset(125.0)
\tglobal.ui_manager.show_unique_children(["Autoshop"])
\tvisible = false
\tposition.y = -get_rect().size.y
\tif OS.get_name() != "Android":
\t\tInput.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
\tawait global.ui_manager.disable_black()


func _on_visibility_changed() -> void:
\tset_physics_process(true)
'''
p_popup.write_text(popup)
PY

cat > "$ROOT/export_presets.cfg" <<'PRESETS'
[preset.0]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/WorldVehicles3D-debug.apk"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
gradle_build/use_gradle_build=false
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
version/code=1
version/name="1.0"
package/unique_name="com.amrmohamed.worldvehicles3d"
package/name="World Vehicles 3D"
package/signed=true
screen/immersive_mode=true
PRESETS

mkdir -p "$ROOT/.github/workflows"
cat > "$ROOT/.github/workflows/build-android.yml" <<'YAML'
name: Android Debug APK
on:
  push:
    branches: [main]
  workflow_dispatch:
permissions:
  contents: read
env:
  GODOT_VERSION: "4.6"
jobs:
  android-debug:
    name: Godot 4.6 Android debug export
    runs-on: ubuntu-24.04
    container:
      image: barichello/godot-ci:4.6
    steps:
      - name: Checkout
        uses: actions/checkout@v4
      - name: Cache imported resources
        uses: actions/cache@v4
        with:
          path: .godot/imported
          key: godot-4.6-android-import-$GITHUB_REF_NAME
          restore-keys: |
            godot-4.6-android-import-
      - name: Prepare matching Godot 4.6 export templates
        run: |
          mkdir -p "$HOME/.local/share/godot/export_templates" "$HOME/.config"
          if [ -d /root/.config/godot ] && [ ! -d "$HOME/.config/godot" ]; then
            cp -a /root/.config/godot "$HOME/.config/godot"
          fi
          if [ -d "/root/.local/share/godot/export_templates/$GODOT_VERSION.stable" ] && [ ! -d "$HOME/.local/share/godot/export_templates/$GODOT_VERSION.stable" ]; then
            cp -a "/root/.local/share/godot/export_templates/$GODOT_VERSION.stable" "$HOME/.local/share/godot/export_templates/"
          fi
          godot --headless --version | grep -F "$GODOT_VERSION."
          test -s "$HOME/.local/share/godot/export_templates/$GODOT_VERSION.stable/android_debug.apk"
      - name: Bounded headless import
        run: |
          timeout 240s godot --headless --path "$PWD" --import --quit
          test -d .godot/imported
      - name: Export Android debug APK
        run: |
          mkdir -p build
          timeout 240s godot --headless --path "$PWD" --export-debug "Android" build/WorldVehicles3D-debug.apk
          test -s build/WorldVehicles3D-debug.apk
      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: WorldVehicles3D-Android-debug
          path: build/WorldVehicles3D-debug.apk
          if-no-files-found: error
YAML

docker run --rm -v "$ROOT:/workspace" -w /workspace -e GODOT_VERSION=4.6 barichello/godot-ci:4.6 bash -lc '
  set -euo pipefail
  godot --headless --version
  timeout 240s godot --headless --path /workspace --import --quit
  test -d /workspace/.godot/imported
  mkdir -p /workspace/build
  timeout 240s godot --headless --path /workspace --export-debug "Android" /workspace/build/WorldVehicles3D-debug.apk
  test -s /workspace/build/WorldVehicles3D-debug.apk
'

if grep -RniE '32kda/vehicle_sample|zylann\.hterrain|debug_draw_3d|DebugDraw3D' --exclude-dir=.git --exclude-dir=.godot "$ROOT"; then
  echo "Legacy vehicle_sample / HTerrain / DebugDraw3D reference remains." >&2
  exit 1
fi
grep -Fq 'config/features=PackedStringArray("4.6", "GL Compatibility")' "$ROOT/project.godot"
grep -Fq 'renderer/rendering_method="gl_compatibility"' "$ROOT/project.godot"
grep -Fq 'renderer/rendering_method.mobile="gl_compatibility"' "$ROOT/project.godot"
! grep -Fq '[editor_plugins]' "$ROOT/project.godot"
test -f "$ROOT/Scripts/ui/mobile_hud.gd"
test -f "$ROOT/export_presets.cfg"
test -f "$ROOT/.github/workflows/build-android.yml"

git -C "$ROOT" config user.name "github-actions[bot]"
git -C "$ROOT" config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git -C "$ROOT" add -A
git -C "$ROOT" commit -m "Pivot main onto Seerban godot-vehicle (Godot 4.6)"
git -C "$ROOT" push origin HEAD:main
echo "UPSTREAM_SOURCE_SHA=$UPSTREAM_SHA"
echo "MIGRATED_MAIN_SHA=$(git -C "$ROOT" rev-parse HEAD)"
