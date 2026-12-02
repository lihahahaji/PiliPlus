#!/usr/bin/env bash
# bash port of lib/scripts/patch.ps1 (android flow)
# Patches the local Flutter SDK and pub-cache packages (material_ui) in place.
# Undo SDK changes with: git -C "$FLUTTER_ROOT" checkout -- .
set -euo pipefail

platform="${1:-android}"
if [ "$platform" != "android" ]; then
  echo "unsupported platform: $platform (only android is ported)" >&2
  exit 1
fi

workspace="$(cd "$(dirname "$0")/../.." && pwd)"
flutter_bin="$(command -v flutter)"
if [ -z "$flutter_bin" ]; then
  echo "flutter not found in PATH" >&2
  exit 1
fi
flutter_root="$(cd "$(dirname "$flutter_bin")/.." && pwd)"
pub_cache="${PUB_CACHE:-$HOME/.pub-cache}"
hosted_dir="$pub_cache/hosted/pub.dev"

export GIT_AUTHOR_NAME=ci GIT_AUTHOR_EMAIL=example@example.com
export GIT_COMMITTER_NAME=ci GIT_COMMITTER_EMAIL=example@example.com

framework_patches=(
  modal_barrier text_selection mouse_cursor image_anim layout_builder
  navigation_drawer popup_menu fab null_safety_for_selectable_region
  selectable_region editable_text text_field scroll_position scrollable
  scrollable_gesture draggable_scrollable_sheet scaffold text text_painter
  sliver refresh_indicator double_tap_gesture media_query
  bottom_sheet_android scroll_view navigator
)

material_patches=(
  material/modal_barrier_material material/navigation_drawer material/popup_menu
  material/fab material/text_field material/scaffold material/refresh_indicator
  material/tabs material/bottom_sheet_android
)

echo "== patching Flutter SDK: $flutter_root =="
git -C "$flutter_root" reset --hard HEAD
for p in "${framework_patches[@]}"; do
  git -C "$flutter_root" apply "$workspace/lib/scripts/$p.patch"
  echo "applied: $p.patch"
done

echo "== refreshing material_ui in pub cache =="
rm -rf "$hosted_dir"/material_ui-*
(cd "$workspace" && flutter pub get)
material_dir="$(ls -d "$hosted_dir"/material_ui-* 2>/dev/null | sort | tail -1)"
if [ -z "$material_dir" ]; then
  echo "material_ui package not found in pub cache" >&2
  exit 1
fi
echo "material_ui dir: $material_dir"
for p in "${material_patches[@]}"; do
  (cd "$material_dir" && git apply "$workspace/lib/scripts/$p.patch")
  echo "applied: $p.patch"
done

echo "== done =="
