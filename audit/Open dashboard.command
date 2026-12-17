#!/bin/sh
# Double-click in Finder: opens the dashboard with tick boxes that save.
cd "$(dirname "$0")/.." && exec python3 tools/quest_audit/serve.py
