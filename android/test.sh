#!/bin/sh
set -eu
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
src=app/src/main/java/in/nightpocket/beta
javac -encoding UTF-8 -d "$out" "$src/ExitGesture.java" "$src/PinSession.java" \
    "$src/QuietSession.java" "$src/PanelGate.java" tests/*.java
for suite in GestureTest PinSessionTest QuietSessionTest PanelGateTest; do
    java -ea -cp "$out" "in.nightpocket.beta.$suite"
done
