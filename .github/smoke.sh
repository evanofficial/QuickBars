#!/usr/bin/env bash
# Usage: smoke.sh launch|a11y|tests. Each check is independent and runs on its own emulator.
set -u
P=dev.trooped.tvquickbars.launchtest; T=dev.trooped.tvquickbars.debug; rc=0
S=$P/dev.trooped.tvquickbars.services.QuickBarService
fail() { echo "FAIL: $1"; rc=1; }
# until_ok SECONDS CMD...: retry every second until CMD succeeds
until_ok() { local n=$1; shift; for ((i=0; i<n; i++)); do "$@" && return 0; sleep 1; done; return 1; }
resumed() { adb shell dumpsys activity activities | grep -iE 'ResumedActivity' | tee out/resumed.txt | grep -q "$1/"; }
bound() { adb shell dumpsys accessibility | grep -iE 'Bound services|Enabled services|Crashed services' | tee out/a11y.txt | grep -i 'Bound services' | grep -q 'label='; }
row() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null; adb pull /sdcard/ui.xml out/ui.xml >/dev/null
  xy=$(grep -oE "text=\"[^\"]*\($T\)\"[^>]*bounds=\"\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]\"" out/ui.xml | grep -oE '\[[0-9]+,[0-9]+\]' | tr -d '[]' | tr ',\n' '  ' | awk '{print int(($1+$3)/2), int(($2+$4)/2)}')
  [ -n "$xy" ]
}
mkdir -p out
adb install apk/debug/app-debug.apk || fail "install"
adb logcat -c

case "$1" in
launch)
  adb install old/*.apk || fail "target install"
  echo "home screen entries:"
  adb shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LEANBACK_LAUNCHER | grep "$P/" | tee out/home.txt
  [ "$(grep -c . out/home.txt)" = 1 ] && grep -q LaunchTestActivity out/home.txt || fail "expected only the test screen on the home screen"
  # open it the way the home screen does
  adb shell monkey -p $P -c android.intent.category.LEANBACK_LAUNCHER 1
  until_ok 30 resumed $P || fail "test screen did not open"
  until_ok 10 row || fail "target not listed"
  echo "row at: $xy"
  adb exec-out screencap -p > out/1-list.png
  adb shell input tap $xy
  until_ok 30 resumed $T || fail "target did not open"
  cat out/resumed.txt; sleep 3
  adb exec-out screencap -p > out/2-launched.png
  ;;
a11y)
  adb shell settings put secure enabled_accessibility_services $S
  adb shell settings put secure accessibility_enabled 1
  until_ok 30 bound || fail "service did not bind"
  sleep 30 # has to stay bound, not just start
  bound || fail "service not bound after 30s"
  cat out/a11y.txt
  echo "setting: $(adb shell settings get secure enabled_accessibility_services)"
  adb logcat -d | grep -E 'QuickBarService|leaked' | tee out/a11y-log.txt
  grep -q 'onUnbind' out/a11y-log.txt && fail "service unbound"
  ;;
tests)
  adb install apk/androidTest/debug/app-debug-androidTest.apk
  adb shell am instrument -w $P.test/androidx.test.runner.AndroidJUnitRunner | tee out/tests.txt
  grep -q "^OK (2 tests)" out/tests.txt || fail "tests"
  ;;
*) fail "unknown check $1" ;;
esac

adb logcat -d -b crash | tee out/crash.txt
grep -q "$P" out/crash.txt && fail "crashed"
[ $rc = 0 ] && echo "PASS: $1"
exit $rc
