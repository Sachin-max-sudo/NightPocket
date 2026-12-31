#!/bin/sh
set -eu
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
src=app/src/main/java/in/nightpocket/beta
javac -encoding UTF-8 -d "$out" tests/fake/android/os/*.java "$src/ExitGesture.java" "$src/PinSession.java" "$src/QuietSession.java" "$src/PanelGate.java" "$src/UpdateRelease.java" "$src/SessionTiming.java" "$src/SessionTimer.java" "$src/ModePolicy.java" "$src/QuickPreferenceModel.java" "$src/ReportForm.java" tests/*Test.java
for suite in GestureTest PinSessionTest QuietSessionTest PanelGateTest UpdateReleaseTest SessionTimerTest ModePolicyTest QuickPreferencesTest ReportFormTest; do
    java -ea -cp "$out" "in.nightpocket.beta.$suite"
done
