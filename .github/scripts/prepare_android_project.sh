#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: prepare_android_project.sh /path/to/vehicle_sample" >&2
  exit 2
fi

PROJECT_DIR="$1"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

test -f "$PROJECT_DIR/project.godot"
test -f "$PROJECT_DIR/world.tscn"
test -f "$PROJECT_DIR/vehicles/lc80.gd"
test -f "$PROJECT_DIR/game.gd"

mkdir -p "$PROJECT_DIR/mobile" "$PROJECT_DIR/scripts/tests"
cp "$REPO_ROOT/.github/mobile/TouchHUD.gd" "$PROJECT_DIR/mobile/TouchHUD.gd"
cp "$REPO_ROOT/.github/mobile/TouchHUD.tscn" "$PROJECT_DIR/mobile/TouchHUD.tscn"
cp "$REPO_ROOT/.github/mobile/startup_self_test.gd" "$PROJECT_DIR/scripts/tests/startup_self_test.gd"
cp "$REPO_ROOT/export_presets.cfg" "$PROJECT_DIR/export_presets.cfg"
cp "$REPO_ROOT/licenses/vehicle_sample-MIT.txt" "$PROJECT_DIR/LICENSE"

python3 - "$PROJECT_DIR" <<'PY'
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])

# Drop editor/debug-only add-ons. HTerrain is intentionally retained because
# world.tscn instantiates HTerrain and its detail-layer scripts at runtime.
import shutil
for addon_name in ("debug_draw_3d", "script-ide"):
    shutil.rmtree(root / "addons" / addon_name, ignore_errors=True)
shutil.rmtree(root / "examples_dd3d", ignore_errors=True)

# Godot may have generated this list during an earlier import. Never leave a
# stale native-extension registration pointing into the removed debug add-on.
extension_list = root / ".godot" / "extension_list.cfg"
if extension_list.exists():
    kept = [
        line for line in extension_list.read_text(encoding="utf-8").splitlines(keepends=True)
        if "debug_draw_3d" not in line.lower()
    ]
    extension_list.write_text("".join(kept), encoding="utf-8")

path = root / "project.godot"
text = path.read_text(encoding="utf-8")
text = text.replace('config/name="vehicle_sample"', 'config/name="World Vehicles 3D"')
text = text.replace(
    'config/features=PackedStringArray("4.2", "GL Compatibility")',
    'config/features=PackedStringArray("4.3", "GL Compatibility")'
)

display = """[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/size/window_width_override=1280
window/size/window_height_override=720
window/handheld/orientation=0
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/energy_saving/keep_screen_on=true

"""
if "[display]" not in text:
    text = text.replace("[autoload]", display + "[autoload]", 1)

input_devices = """[input_devices]
pointing/emulate_touch_from_mouse=true
pointing/emulate_mouse_from_touch=true

"""
if "[input_devices]" not in text:
    text = text.replace("[input]", input_devices + "[input]", 1)

def key_event(code: int, char: int = 0) -> str:
    return (
        'Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"",'
        '"device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,'
        '"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,'
        f'"physical_keycode":{code},"key_label":0,"unicode":{char},'
        '"echo":false,"script":null)'
    )

actions = (
    'RESET={\n"deadzone": 0.5,\n"events": [' + key_event(82, 114) + ']\n}\n'
    'CAM={\n"deadzone": 0.5,\n"events": [' + key_event(67, 99) + ']\n}\n'
    'TURBO={\n"deadzone": 0.5,\n"events": [' + key_event(4194325) + ']\n}\n'
    'HANDBRAKE={\n"deadzone": 0.5,\n"events": [' + key_event(4194326) + ']\n}\n\n'
)
if "\nRESET={" not in text:
    if "\n[physics]" not in text:
        raise SystemExit("Missing [physics] section in project.godot")
    text = text.replace("\n[physics]", "\n" + actions + "[physics]", 1)

rendering = """[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
anti_aliasing/quality/msaa_3d=0
anti_aliasing/quality/msaa_2d=0
anti_aliasing/quality/screen_space_aa=0
scaling_3d/scale=1.0
environment/defaults/default_clear_color=Color(0.823529, 0.823529, 0.823529, 1)
"""
match = re.search(r"(?m)^\[rendering\]\s*$", text)
if match:
    text = text[:match.start()] + rendering
else:
    text = text.rstrip() + "\n\n" + rendering
# Headless import/export must not initialize editor-only plugin UI. In particular,
# zylann.hterrain registers editor inspectors and SVG tool icons that can crash
# the headless shader/import path in the CI container. Runtime scripts/resources
# remain enabled; only the editor plugin registration is removed.
# Remove the complete editor_plugins section without regex escaping hazards.
# Keep all following project sections intact.
lines = text.splitlines(keepends=True)
filtered = []
skip_editor_plugins = False
for line in lines:
    if line.lstrip().startswith("[") and line.rstrip().endswith("]"):
        skip_editor_plugins = line.strip() == "[editor_plugins]"
        if skip_editor_plugins:
            continue
    if not skip_editor_plugins:
        filtered.append(line)
text = "".join(filtered)

# Strip any legacy Debug Draw 3D project settings; the add-on is removed above.
project_lines = text.splitlines(keepends=True)
cleaned = []
skip_debug_draw_section = False
for line in project_lines:
    stripped = line.strip()
    if stripped.startswith("[") and stripped.endswith("]"):
        skip_debug_draw_section = stripped.lower() == "[debug_draw_3d]"
        if skip_debug_draw_section:
            continue
    if not skip_debug_draw_section:
        cleaned.append(line)
text = "".join(cleaned)
path.write_text(text, encoding="utf-8")

# DebugDraw3D is optional visualization only. Remove its calls from runtime
# scripts rather than leaving unresolved global-class references after deleting
# the add-on. Keep the existing debug_draw properties for scene compatibility.
debug_call_replacements = {
    "vehicles/CarController.gd": [
        ("""\t\tif debug_draw:
\t\t\tfor my_point in prev_points_buf:
\t\t\t\tif my_point != null:
\t\t\t\t\tDebugDraw3D.draw_sphere(my_point,0.4,Color.DARK_GREEN)\t
""", ""),
        ("""\t\tif debug_draw:
\t\t\tDebugDraw3D.draw_sphere(target_point, 0.5, Color.RED)
""", ""),
        ("""\t\t\tif debug_draw:
\t\t\t\tDebugDraw3D.draw_line_hit(from,global_target,pos,true,0.5,Color.GREEN,Color.RED)
""", ""),
        ("""\t\t\tif debug_draw:
\t\t\t\tDebugDraw3D.draw_line(from, global_target, Color.GREEN)
""", ""),
    ],
    "vehicles/AICar.gd": [
        ("""\t\tif debug_draw:
\t\t\tDebugDraw3D.draw_arrow_line(from, to_look, Color.CRIMSON, 0.3)
""", ""),
    ],
    "weapons/x_missle.gd": [
        ("""\tif debug_draw:
\t\tDebugDraw3D.draw_sphere(from, 0.3, Color.GREEN)
""", ""),
        ("""\tif debug_draw:
\t\tDebugDraw3D.draw_arrow_line(from, from + (to_target.normalized() * dist_from_launcher * TARGET_POINT_COEF), arrow_color, 0.4, true)
""", ""),
    ],
}
for relative_path, replacements in debug_call_replacements.items():
    script_path = root / relative_path
    source = script_path.read_text(encoding="utf-8")
    for old, new in replacements:
        if old not in source:
            raise SystemExit(f"Expected DebugDraw3D block missing in {relative_path}")
        source = source.replace(old, new, 1)
    if "DebugDraw3D" in source:
        raise SystemExit(f"Unremoved DebugDraw3D reference in {relative_path}")
    script_path.write_text(source, encoding="utf-8")

scene_path = root / "world.tscn"
scene = scene_path.read_text(encoding="utf-8")
resource = '[ext_resource type="PackedScene" path="res://mobile/TouchHUD.tscn" id="90_mobile_hud"]'
if resource not in scene:
    lines = scene.splitlines()
    idx = next((i for i, line in enumerate(lines) if line.startswith("[sub_resource ")), None)
    if idx is None:
        raise SystemExit("Could not locate a sub_resource in world.tscn")
    lines.insert(idx, resource)
    header = re.match(r"\[gd_scene load_steps=(\d+)", lines[0])
    if header is None:
        raise SystemExit("Could not parse world.tscn header")
    lines[0] = lines[0][:header.start(1)] + str(int(header.group(1)) + 1) + lines[0][header.end(1):]
    scene = "\n".join(lines) + "\n"

root_script = 'script = ExtResource("1_hdbne")'
hud_node = '[node name="MobileTouchHUD" parent="." instance=ExtResource("90_mobile_hud")]'
if hud_node not in scene:
    if root_script not in scene:
        raise SystemExit("Could not locate root game script in world.tscn")
    scene = scene.replace(root_script, root_script + "\n\n" + hud_node, 1)
scene_path.write_text(scene, encoding="utf-8")

game_path = root / "game.gd"
game = game_path.read_text(encoding="utf-8")
if "var _camera_zoomed_out" not in game:
    game = game.replace("var started = false", "var started = false\nvar _camera_zoomed_out = false", 1)
start = game.find("func _process(delta):")
end = game.find("\nfunc set_state(state):", start)
if start < 0 or end < 0:
    raise SystemExit("Could not locate game.gd input handlers")
replacement = """func _process(_delta):
	if Input.is_action_just_pressed("RESET") and gameState != GameState.READY:
		Events.set_game_state.emit(GameState.READY)
	elif Input.is_action_just_pressed("ESC"):
		if gameState == GameState.STARTED:
			Events.set_game_state.emit(GameState.PAUSED)
		elif gameState == GameState.PAUSED:
			Events.set_game_state.emit(GameState.STARTED)

	if Input.is_action_just_pressed("CAM"):
		var player = world.get_node_or_null("lc80_export")
		if player != null:
			var camera_arm = player.get_node_or_null("SpringArm3D")
			if camera_arm != null:
				camera_arm.spring_length = 9.0 if not _camera_zoomed_out else 5.0
				_camera_zoomed_out = not _camera_zoomed_out

"""
game = game[:start] + replacement + game[end + 1:]
game_path.write_text(game, encoding="utf-8")

car_path = root / "vehicles/lc80.gd"
car = car_path.read_text(encoding="utf-8")
old_engine = '\t\tengine_force = lerp(engine_force, throt_input * horse_power, accel_speed * delta)'
new_engine = (
    '\t\tvar drive_multiplier = 1.45 if Input.is_action_pressed("TURBO") else 1.0\n'
    '\t\tengine_force = lerp(engine_force, throt_input * horse_power * drive_multiplier, accel_speed * delta)'
)
if old_engine in car:
    car = car.replace(old_engine, new_engine, 1)
elif new_engine not in car:
    raise SystemExit("Missing original engine-force statement in vehicles/lc80.gd")

old_brake = (
    '\t\tvar brake_input = Input.get_action_strength("SPACE")\n'
    '\t\tif brake_input != 0:\n'
    '\t\t\tbrake = lerp(brake, brake_power * brake_input, brake_speed * delta)'
)
new_brake = (
    '\t\tvar brake_input = Input.get_action_strength("SPACE")\n'
    '\t\tvar handbrake_active = Input.is_action_pressed("HANDBRAKE")\n'
    '\t\tif handbrake_active:\n'
    '\t\t\tbrake_input = 1.0\n'
    '\t\tvar active_brake_power = brake_power * (1.7 if handbrake_active else 1.0)\n'
    '\t\tbrake = lerp(brake, active_brake_power * brake_input, brake_speed * delta)'
)
if old_brake in car:
    car = car.replace(old_brake, new_brake, 1)
elif new_brake not in car:
    raise SystemExit("Missing original brake statement in vehicles/lc80.gd")
car_path.write_text(car, encoding="utf-8")

menu_path = root / "MainMenu.tscn"
menu = menu_path.read_text(encoding="utf-8")
menu = menu.replace('text = "Crazy Ride"', 'text = "WORLD VEHICLES"', 1)
menu = menu.replace('text = "Start game"', 'text = "PLAY"', 1)
menu_path.write_text(menu, encoding="utf-8")

readme_path = root / "README.md"
readme = readme_path.read_text(encoding="utf-8") if readme_path.exists() else "# World Vehicles 3D\n"
marker = "## Android adaptation in this repository"
if marker not in readme:
    readme += (
        "\n\n" + marker + "\n"
        "This Android build uses the upstream MIT Godot vehicle sample "
        "[32kda/vehicle_sample](https://github.com/32kda/vehicle_sample), "
        "pinned to commit 7ce6dcb953bb006dd94fa98723398d94745779bb. "
        "The upstream MIT license and copyright notice are retained in LICENSE. "
        "The landscape GL Compatibility settings and scene-instanced multi-touch "
        "CanvasLayer HUD are applied by this repository's build overlay.\n"
    )
readme_path.write_text(readme, encoding="utf-8")

print("Prepared pinned upstream vehicle_sample with Android landscape, GL Compatibility, and multi-touch HUD.")
PY

echo "Android overlay applied to $PROJECT_DIR"
