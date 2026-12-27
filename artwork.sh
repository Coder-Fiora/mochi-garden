#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
swiftc -swift-version 5 Sources/Ink.swift Sources/Cat.swift Sources/Plant.swift Sources/Reef.swift Artwork/main.swift -o .build/artwork
.build/artwork --demo
