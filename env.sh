#!/usr/bin/env bash
# Source this file at the start of every new shell session for this project:
#   source env.sh
#
# Sets up: Swift 6.2 toolchain on PATH, TOOLCHAINS env var for xcrun,
# and ESP-IDF's export.sh so idf.py is available.

export PATH=/Library/Developer/Toolchains/swift-6.2-RELEASE.xctoolchain/usr/bin:$PATH
export TOOLCHAINS=org.swift.6200202509111a
source ~/esp-idf/export.sh

# Quick sanity check
echo ""
echo "Environment ready:"
swiftc --version 2>/dev/null | head -1
idf.py --version 2>/dev/null
