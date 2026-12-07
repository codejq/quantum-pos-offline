#!/usr/bin/env bash
# Installs the APK on the CI emulator, walks through the main screens by
# tapping visible text, and saves screenshots to screenshots/.
set -u
APK="$1"
PKG=com.quantumbilling.pos
OUT=screenshots
mkdir -p "$OUT"

adb install -r "$APK"
adb shell am start -n "$PKG/com.quantumbilling.quantum_pos.MainActivity"
sleep 12

shot() { noanr; adb exec-out screencap -p > "$OUT/$1.png"; echo "shot $1"; }

# Close the emulator's own "<app> isn't responding" dialogs (Pixel Launcher on a slow CI GPU).
noanr() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1
  local b
  b=$(python3 - <<'PY2'
import re, xml.etree.ElementTree as ET
nodes = list(ET.parse('/tmp/ui.xml').iter('node'))
if any("isn't responding" in (n.get('text') or '') for n in nodes):
    for n in nodes:
        if (n.get('text') or '') == 'Wait':
            x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds'))); print((x1 + x2) // 2, (y1 + y2) // 2); break
PY2
)
  [ -n "$b" ] && { echo "closed an ANR dialog"; adb shell input tap $b; sleep 2; }
  return 0
}

# Tap the centre of the first UI node whose text or content-desc contains $1.
tap() {
  noanr
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1
  local b
  b=$(python3 - "$1" <<'PY'
import re, sys, xml.etree.ElementTree as ET
want = sys.argv[1]
for n in ET.parse('/tmp/ui.xml').iter('node'):
    if want in (n.get('text') or '') or want in (n.get('content-desc') or ''):
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds')))
        print((x1 + x2) // 2, (y1 + y2) // 2)
        break
PY
)
  if [ -z "$b" ]; then echo "not found: $1"; return 1; fi
  adb shell input tap $b
  sleep 2
}

back() { adb shell input keyevent KEYCODE_BACK; sleep 2; }

shot 01-onboarding
tap "Start" && sleep 4
shot 02-home
tap "New sale" && sleep 3
tap "Orange juice"; tap "Orange juice"; tap "Milk 1 L"; tap "Bread"
shot 03-sell
tap "Checkout" && sleep 2
shot 04-checkout
tap "Pay" && sleep 4
shot 05-invoice
back; back
tap "Products" && sleep 2
shot 06-products
back
tap "Reports" && sleep 3
shot 07-reports
back
# The Settings tile sits under the "New sale" button: scroll it into view first.
adb shell input swipe 540 1700 540 900 400; sleep 2
tap "Settings" && sleep 2
shot 08-settings

# Second pass in Arabic (right-to-left, Lalezar headings).
adb shell pm clear "$PKG" >/dev/null
adb shell am start -n "$PKG/com.quantumbilling.quantum_pos.MainActivity"
sleep 10
tap "English" && tap "العربية" && sleep 2
shot ar-01-onboarding
tap "ابدأ" && sleep 4
shot ar-02-home
tap "بيع جديد" && sleep 3
tap "حليب"; tap "خبز"; tap "خبز"
shot ar-03-sell
tap "إتمام البيع" && sleep 2
tap "دفع" && sleep 4
shot ar-04-invoice

# The launcher icon in the app drawer.
adb shell input keyevent KEYCODE_HOME; sleep 2
adb shell input swipe 540 1800 540 400 300; sleep 3
shot 99-launcher

# Fail the job if the app crashed at any point.
if adb logcat -d | grep -q "FATAL EXCEPTION"; then
  adb logcat -d | grep -A 30 "FATAL EXCEPTION" | head -80
  exit 1
fi
echo done
