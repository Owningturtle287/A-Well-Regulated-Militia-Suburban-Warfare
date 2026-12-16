#!/bin/sh
# Optional lighting rebuild for changes to static geometry and lamp placements.
set -eu
cd "$(dirname "$0")/.."
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
engine=${GODOT:-godot}
"$engine" --headless --import
"$engine" --headless --script Build/Survey.gd -- "$scratch/scene.raw"
"${CXX:-g++}" -O3 -std=c++17 -fopenmp Build/Bounce.cpp -o "$scratch/bounce"
"$scratch/bounce" "$scratch/scene.raw" "$scratch/light.raw"
python3 Build/PackLight.py "$scratch/light.raw"
"$engine" --headless --import
