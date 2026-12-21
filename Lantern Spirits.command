#!/bin/zsh
# Run the editable project so JSON changes are picked up on the next launch.
set -eu
project="${0:A:h}/godot"
candidates=("${GODOT_BIN:-}" "${commands[godot]:-}" /Applications/Godot*.app/Contents/MacOS/Godot(NOn))
for engine in "${candidates[@]}"; do
  if [[ -x "$engine" && -f "$engine" ]]; then
    if [[ ! -f "$project/.godot/global_script_class_cache.cfg" ]]; then
      "$engine" --headless --path "$project" --import
    fi
    exec "$engine" --path "$project" res://demo.tscn "$@"
  fi
done
print -u2 'Godot 4.6 is required. Set GODOT_BIN to the path of the Godot executable.'
exit 1
