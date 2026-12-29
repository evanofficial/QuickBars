#!/usr/bin/env bash
# Checks the launch test screen against a separate leanback-only app, and that the accessibility service stays up.
set -u
P=dev.trooped.tvquickbars.launchtest; T=dev.trooped.tvquickbars.debug; rc=0
S=$P/dev.trooped.tvquickbars.services.QuickBarService
fail() { echo "FAIL: $1"; rc=1; }
resumed() { adb shell dumpsys activity activities | grep -iE 'ResumedActivity'; }
mkdir -p out
adb install old/*.apk || fail "target install"
adb install apk/debug/app-debug.apk || fail "install"
adb logcat -c

echo "== launch test screen"
adb shell am start -W -n $P/dev.trooped.tvquickbars.LaunchTestActivity; sleep 15
adb exec-out screencap -p > out/1-list.png
adb shell uiautomator dump /sdcard/ui.xml; adb pull /sdcard/ui.xml out/ui.xml
xy=$(grep -oE "text=\"[^\"]*\($T\)\"[^>]*bounds=\"\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]\"" out/ui.xml | grep -oE '\[[0-9]+,[0-9]+\]' | tr -d '[]' | tr ',\n' '  ' | awk '{print int(($1+$3)/2), int(($2+$4)/2)}')
echo "row at: $xy"
[ -n "$xy" ] && adb shell input tap $xy || fail "target not listed"
sleep 15
adb exec-out screencap -p > out/2-launched.png
resumed | tee out/resumed.txt
grep -q "$T/" out/resumed.txt || fail "target did not open"

echo "== accessibility service"
adb shell settings put secure enabled_accessibility_services $S
adb shell settings put secure accessibility_enabled 1
sleep 30
echo "setting: $(adb shell settings get secure enabled_accessibility_services)"
adb shell dumpsys accessibility | grep -iE 'Bound services|Enabled services|Crashed services' | tee out/a11y.txt
adb logcat -d | grep -E 'QuickBarService|leaked' | tee out/a11y-log.txt
grep -i 'Bound services' out/a11y.txt | grep -q 'label=' || fail "service not bound after 30s"
grep -q 'onUnbind' out/a11y-log.txt && fail "service unbound"

echo "== crashes"
adb logcat -d -b crash | tee out/crash.txt
grep -q "$P" out/crash.txt && fail "crashed"

echo "== launch tests"
adb install apk/androidTest/debug/app-debug-androidTest.apk
adb shell am instrument -w $P.test/androidx.test.runner.AndroidJUnitRunner | tee out/tests.txt
grep -q "^OK (2 tests)" out/tests.txt || fail "tests"
exit $rc
