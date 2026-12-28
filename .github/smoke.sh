#!/usr/bin/env bash
# Checks that the test build opens and that leanback-only apps can be launched.
set -u
P=dev.trooped.tvquickbars.debug; A=$P/dev.trooped.tvquickbars.ui.SplashActivity; rc=0
mkdir -p out
echo "== previously published build"
adb install old/*.apk && adb logcat -c && adb shell am start -W -n $A; sleep 8
adb logcat -d -b crash | tee out/old-crash.txt | head -30
adb uninstall $P
echo "== new build"
adb install apk/debug/app-debug.apk && adb logcat -c && adb shell am start -W -n $A; sleep 20
adb exec-out screencap -p > out/new.png
adb shell dumpsys activity activities | grep -iE 'ResumedActivity' | tee out/resumed.txt
adb logcat -d -b crash | tee out/new-crash.txt
adb shell pidof $P || { echo "FAIL: not running"; rc=1; }
grep -q "$P" out/new-crash.txt && { echo "FAIL: crashed"; rc=1; }
echo "== launch tests"
adb install apk/androidTest/debug/app-debug-androidTest.apk
adb shell am instrument -w $P.test/androidx.test.runner.AndroidJUnitRunner | tee out/tests.txt
grep -q "^OK (2 tests)" out/tests.txt || { echo "FAIL: tests"; rc=1; }
exit $rc
