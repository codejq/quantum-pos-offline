#!/usr/bin/env bash
# ZATCA Phase 2 end-to-end test in the app, against the ZATCA developer sandbox:
# seller setup, onboarding (OTP 123345), a sale with discount + service charge,
# "Send to ZATCA", auto-send, void -> credit note, "Send pending".
# Writes screenshots and screen texts to zatca/, and a summary at the end.
set -u
PKG=com.quantumbilling.pos
OUT=zatca
mkdir -p "$OUT"
STEP=0

shot() { STEP=$((STEP+1)); local f="$OUT/$(printf %02d $STEP)-$1"; adb exec-out screencap -p > "$f.png"; texts > "$f.txt"; cp /tmp/ui.xml "$f.xml"; echo "shot $1"; }

dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1; }

# All visible texts on screen, one per line.
texts() {
  dump
  python3 - <<'PY'
import xml.etree.ElementTree as ET
for n in ET.parse('/tmp/ui.xml').iter('node'):
    for k in ('text', 'content-desc', 'hint'):
        v = (n.get(k) or '').strip()
        if v: print(v.replace('\n', ' | '))
PY
}

# Centre of the first node whose text/content-desc/hint contains $1 ($2 = class filter, optional).
find() {
  dump
  python3 - "$1" "${2:-}" <<'PY'
import re, sys, xml.etree.ElementTree as ET
want, cls = sys.argv[1], sys.argv[2]
for n in ET.parse('/tmp/ui.xml').iter('node'):
    if cls and cls not in (n.get('class') or ''): continue
    if any(want in (n.get(k) or '') for k in ('text', 'content-desc', 'hint')):
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds')))
        if x2 > x1 and y2 > y1:
            print((x1 + x2) // 2, (y1 + y2) // 2); break
PY
}

tap() {
  local b
  for i in 1 2 3; do
    b=$(find "$1" "${2:-}")
    if [ -n "$b" ]; then adb shell input tap $b; sleep 2; return 0; fi
    sleep 2
  done
  echo "NOT FOUND: $1"; return 1
}

# Scroll (up first, then down) until $1 is visible, then tap it.
tapscroll() {
  [ -n "$(find "$1" "${2:-}")" ] && { tap "$1" "${2:-}"; return; }
  for k in $(seq 1 6); do
    adb shell input swipe 540 700 540 1500 400; sleep 1
    [ -n "$(find "$1" "${2:-}")" ] && { tap "$1" "${2:-}"; return; }
  done
  for k in $(seq 1 16); do
    adb shell input swipe 540 1600 540 900 400; sleep 1
    [ -n "$(find "$1" "${2:-}")" ] && { tap "$1" "${2:-}"; return; }
  done
  echo "NOT FOUND (scrolled): $1"; return 1
}

# Hide the keyboard if it is showing (a Back press otherwise leaves the screen).
hidekb() { adb shell dumpsys input_method | grep -qiE "mInputShown=true|InputViewShown=true|mDecorViewVisible=true" && { adb shell input keyevent KEYCODE_BACK; sleep 1; }; return 0; }

# Type into the focused field, replacing its content.
typein() {
  adb shell input keyevent KEYCODE_MOVE_END
  for i in $(seq 1 30); do adb shell input keyevent KEYCODE_DEL; done
  adb shell input text "${1// /%s}"; sleep 1
}

# Scroll (up, then down) until $1 is on screen.
seek() {
  [ -n "$(find "$1")" ] && return 0
  for k in $(seq 1 6); do adb shell input swipe 540 700 540 1500 400; sleep 1; [ -n "$(find "$1")" ] && return 0; done
  for k in $(seq 1 16); do adb shell input swipe 540 1600 540 900 400; sleep 1; [ -n "$(find "$1")" ] && return 0; done
  echo "NOT FOUND (seek): $1"; return 1
}

# Flutter puts a text field's label in the accessibility hint, which uiautomator
# does not dump: tap the $2-th (1-based) text field below the text $1.
edit_after() {
  seek "$1" || return 1
  dump
  local b
  b=$(python3 - "$1" "$2" <<'PY2'
import re, sys, xml.etree.ElementTree as ET
want, idx = sys.argv[1], int(sys.argv[2])
nodes = list(ET.parse('/tmp/ui.xml').iter('node'))
box = lambda n: list(map(int, re.findall(r'\d+', n.get('bounds'))))
top = next(box(n)[3] for n in nodes if any(want in (n.get(k) or '') for k in ('text', 'content-desc')))
eds = sorted((box(n) for n in nodes if 'EditText' in (n.get('class') or '') and box(n)[1] >= top - 5), key=lambda b: (b[1], b[0]))
if len(eds) >= idx:
    x1, y1, x2, y2 = eds[idx - 1]; print((x1 + x2) // 2, (y1 + y2) // 2)
PY2
)
  [ -z "$b" ] && { echo "NO FIELD $2 below: $1"; return 1; }
  adb shell input tap $b; sleep 1
}

# Set the $2-th text field below $1 to $3.
fieldat() { edit_after "$1" "$2" && typein "$3" && hidekb; }

# Text field labelled $1 (EditText), scrolled into view: set to $2.
field() {
  tapscroll "$1" EditText || return 1
  typein "$2"; hidekb
}

# Settings row that opens a text dialog: tap $1, type $2, Save.
dialog_text() { tapscroll "$1" && typein "$2" && tap "Save"; }

home() { for i in 1 2 3 4; do adb shell input keyevent KEYCODE_BACK; sleep 1; done; adb shell am start -n "$PKG/com.quantumbilling.quantum_pos.MainActivity" >/dev/null; sleep 4; }

sale() { # $1 = discount, $2 = service %
  home
  tap "New sale"; sleep 2
  tap "Orange juice"; tap "Milk 1 L"; tap "Bread"
  tap "Checkout" Button; sleep 2
  fieldat "Walk-in customer" 1 "$1"    # discount
  fieldat "Walk-in customer" 2 "$2"    # service charge %
  shot "checkout-$3"
  tapscroll "Pay" Button; sleep 8
}

result() { echo "RESULT $1: $2" | tee -a "$OUT/summary.txt"; }

adb shell pm clear "$PKG" >/dev/null   # the screenshot test leaves the app in Arabic
adb logcat -c
adb shell am start -n "$PKG/com.quantumbilling.quantum_pos.MainActivity" >/dev/null
sleep 8
tap "Start" && sleep 4    # first run: onboarding with sample products

# --- Settings: Saudi Arabia, prices include tax 15 %, VAT number ---------------
adb shell input swipe 540 1700 540 900 400; sleep 2
tap "Settings"; sleep 3
tapscroll "Country"; sleep 2
tapscroll "Saudi Arabia"; sleep 2
tapscroll $'Tax\n'; sleep 2
tap "Prices include tax"; sleep 2
dialog_text "Tax rate" "15"
dialog_text "VAT number" "399999999900003"
shot settings

# --- ZATCA screen: seller details, sandbox, OTP, connect -----------------------
tapscroll "ZATCA e-invoicing (Phase 2)"; sleep 3
# Registered name, CRN, street, building, district, city, postal code, branch, category:
# tap the first field under the heading, then Tab to the next one.
edit_after "Seller details" 1
for v in "Quantum Test Store" 1010010000 "King Fahd Road" 1234 "Al Olaya" Riyadh 12345 "Main branch" Retail; do
  typein "$v"; adb shell input keyevent KEYCODE_TAB; sleep 1
done
hidekb
shot seller
tapscroll "Sandbox"
fieldat "Developer test portal" 1 123345
tapscroll "Connect to ZATCA" Button; sleep 25
shot connect
texts | grep -qi "Connected to ZATCA" && result connect OK || result connect FAIL

# --- Sale 1: discount + service charge, then "Send to ZATCA" --------------------
sale 2 10 1
shot invoice1
tapscroll "Send to ZATCA"; sleep 12
shot invoice1-sent
texts | grep -q "Reported to ZATCA" && result send OK || result send FAIL

# --- Auto-send on, sale 2 reports by itself -------------------------------------
home
adb shell input swipe 540 1700 540 900 400; sleep 2
tap "Settings"; sleep 3
tapscroll "ZATCA e-invoicing (Phase 2)"; sleep 3
tapscroll "Send invoices automatically"; sleep 2
shot autosend-on
sale 0 5 2
sleep 10
shot invoice2
texts | grep -q "Reported to ZATCA" && result autosend OK || result autosend FAIL

# --- Void sale 2 -> credit note, send it ----------------------------------------
tap "Show menu" || tap "More options"
tap "Void invoice"; sleep 2
tap "OK" Button
sleep 12
shot void
texts | grep -q "Credit note" && result creditnote-card OK || result creditnote-card FAIL
if texts | grep -q "Credit note • Reported to ZATCA"; then result creditnote-sent OK
else tapscroll "Send to ZATCA"; sleep 12; shot creditnote-sent
     texts | grep -q "Credit note • Reported to ZATCA" && result creditnote-sent OK || result creditnote-sent FAIL; fi

# --- Send pending ----------------------------------------------------------------
home
adb shell input swipe 540 1700 540 900 400; sleep 2
tap "Settings"; sleep 3
tapscroll "ZATCA e-invoicing (Phase 2)"; sleep 3
tapscroll "Send pending invoices"; sleep 15
shot send-pending

# --- Errors ------------------------------------------------------------------------
grep -h -i -E "rejected|error|failed|exception|invalid" "$OUT"/*.txt | sort -u > "$OUT/error-texts.txt"
adb logcat -d | grep -A 30 "FATAL EXCEPTION" > "$OUT/fatal.txt" || true
adb logcat -d -s flutter:* > "$OUT/flutter-log.txt" || true
echo "== error texts on screen"; cat "$OUT/error-texts.txt"
echo "== fatal"; head -40 "$OUT/fatal.txt"
echo "== summary"; cat "$OUT/summary.txt"
