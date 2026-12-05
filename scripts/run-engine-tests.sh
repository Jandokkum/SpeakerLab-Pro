#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$ROOT"
SWIFTC="${SWIFTC:-swiftc}"

build_run() {
  local name="$1"; shift
  echo "== $name =="
  "$SWIFTC" -warnings-as-errors "$@" -o "$TMP/$name"
  "$TMP/$name"
}

build_run engine Sources/SpeakerLabPro/Engine/AcousticEngine.swift main.swift
build_run filter Sources/SpeakerLabPro/ProjectModels.swift Sources/SpeakerLabPro/Engine/AcousticEngine.swift Sources/SpeakerLabPro/Engine/FilterSynthesis.swift filter_synthesis_smoke/main.swift
build_run multiway Sources/SpeakerLabPro/ProjectModels.swift Sources/SpeakerLabPro/Engine/AcousticEngine.swift Sources/SpeakerLabPro/Engine/FilterSynthesis.swift Sources/SpeakerLabPro/Engine/ProjectCrossoverAdapter.swift multiway_smoke/main.swift
build_run enclosure Sources/SpeakerLabPro/ProjectModels.swift Sources/SpeakerLabPro/Engine/AcousticEngine.swift Sources/SpeakerLabPro/Engine/FilterSynthesis.swift Sources/SpeakerLabPro/Engine/ProjectCrossoverAdapter.swift enclosure_smoke/main.swift
build_run persistence Sources/SpeakerLabPro/ProjectModels.swift Sources/SpeakerLabPro/Engine/FilterSynthesis.swift project_persistence_smoke/main.swift

echo "Alle SpeakerLab Pro 1.3 engine-tests zijn geslaagd."
