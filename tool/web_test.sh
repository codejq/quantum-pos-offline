#!/usr/bin/env bash
# Web access test: turn on the phone's web server, then sign in, export to
# Excel, import (xlsx and CSV), download a backup and turn it off, with curl
# through adb forward. Writes screenshots and results to web/.
set -u
PKG=com.quantumbilling.pos
OUT=web
mkdir -p "$OUT"
cd "$OUT"
STEP=0
sudo apt-get install -y -qq poppler-utils >/dev/null 2>&1 || true
pip3 install -q --user --break-system-packages openpyxl >/dev/null 2>&1 || pip3 install -q --user openpyxl >/dev/null 2>&1 || true

dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1; }
texts() {
  dump
  python3 - <<'PY'
import xml.etree.ElementTree as ET
for n in ET.parse('/tmp/ui.xml').iter('node'):
    for k in ('text', 'content-desc'):
        v = (n.get(k) or '').strip()
        if v: print(v.replace('\n', ' | '))
PY
}
shot() { STEP=$((STEP+1)); local f="$(printf %02d $STEP)-$1"; adb exec-out screencap -p > "$f.png"; texts > "$f.txt"; echo "shot $1"; }
find() {
  dump
  python3 - "$1" <<'PY'
import re, sys, xml.etree.ElementTree as ET
want = sys.argv[1]
for n in ET.parse('/tmp/ui.xml').iter('node'):
    if any(want in (n.get(k) or '') for k in ('text', 'content-desc')):
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds')))
        if x2 > x1 and y2 > y1:
            print((x1 + x2) // 2, (y1 + y2) // 2); break
PY
}
tap() { local b; for i in 1 2 3; do b=$(find "$1"); [ -n "$b" ] && { adb shell input tap $b; sleep 2; return 0; }; sleep 2; done; echo "NOT FOUND: $1"; return 1; }
tapscroll() {
  for k in $(seq 1 16); do
    [ -n "$(find "$1")" ] && { tap "$1"; return; }
    adb shell input swipe 540 1600 540 900 400; sleep 1
  done
  echo "NOT FOUND (scrolled): $1"; return 1
}
result() { echo "RESULT $1: $2" | tee -a summary.txt; }
check() { if [ "$2" = "$3" ]; then result "$1" OK; else result "$1" "FAIL (got '$2', want '$3')"; fi; }
# Back to the home screen without leaving the app (that would stop the server).
tohome() { for i in 1 2 3; do [ -n "$(find "New sale")$(find "بيع جديد")" ] && return 0; adb shell input keyevent KEYCODE_BACK; sleep 2; done; }
home() { for i in 1 2 3 4; do adb shell input keyevent KEYCODE_BACK; sleep 1; done; adb shell am start -n "$PKG/com.quantumbilling.quantum_pos.MainActivity" >/dev/null; sleep 4; }
U=http://localhost:8080

adb shell pm clear "$PKG" >/dev/null
adb logcat -c
adb shell am start -n "$PKG/com.quantumbilling.quantum_pos.MainActivity" >/dev/null
sleep 8
tap "Start" && sleep 4          # onboarding with the 3 sample products

# --- 1. Home › Web access tile, switch on, address and PIN ----------------------
shot home
tapscroll "Web access"; sleep 3
tap "Off"; sleep 4
shot web-on
PIN=$(grep -oE '^[0-9]{6}$' "$(ls *-web-on.txt)" | head -1)
ADDR=$(grep -oE 'http://[0-9.]+:[0-9]+' "$(ls *-web-on.txt)" | head -1)
echo "address $ADDR pin ${PIN:+(6 digits)}"
[ -n "$PIN" ] && result pin-shown OK || result pin-shown FAIL
PORT=${ADDR##*:}; PORT=${PORT:-8080}
adb forward tcp:8080 tcp:$PORT

# --- 2. HTTP API ------------------------------------------------------------------------
curl -s $U/ > page.html
grep -qi "<html" page.html && result page OK || result page "FAIL ($(head -c 200 page.html))"
check unauth "$(curl -s -o /dev/null -w '%{http_code}' $U/api/products)" 401
check post-without-header "$(curl -s -o /dev/null -w '%{http_code}' -d '{"pin":"000000"}' $U/api/login)" 403
check wrong-pin "$(curl -s -o /dev/null -w '%{http_code}' -H 'X-QP: 1' -d '{"pin":"000000"}' $U/api/login)" 403
LOGIN=$(curl -s -c j -H 'X-QP: 1' -d "{\"pin\":\"$PIN\"}" $U/api/login)
check login "$LOGIN" '{"ok":true}'
curl -s -b j $U/api/products > products.json
N=$(python3 -c 'import json;print(len(json.load(open("products.json"))))')
echo "products: $N"; [ "$N" -ge 3 ] && result products-list OK || result products-list "FAIL ($N)"

check export-code "$(curl -s -b j -o p.xlsx -w '%{http_code}' $U/api/products.xlsx)" 200
python3 - <<'PY' | tee export.txt
import openpyxl
ws = openpyxl.load_workbook('p.xlsx').active
rows = [[c for c in r] for r in ws.iter_rows(values_only=True)]
for r in rows: print(r)
PY
grep -q "Orange juice" export.txt && result export-content OK || result export-content FAIL

# Products screen open in the app while importing: it must update by itself.
tohome
tap "Products"; sleep 3
shot products-before

# xlsx: change the Bread price to 2.75, add "Web Tea".
python3 - <<'PY'
import openpyxl
wb = openpyxl.load_workbook('p.xlsx'); ws = wb.active
head = [c.value for c in ws[1]]
name = next(i for i, h in enumerate(head) if h and 'name' in str(h).lower())
price = next(i for i, h in enumerate(head) if h and 'sale' in str(h).lower() or str(h).lower() == 'price')
for row in ws.iter_rows(min_row=2):
    if row[name].value == 'Bread': row[price].value = 2.75
new = [None] * len(head); new[name] = 'Web Tea'; new[price] = 4.5
ws.append(new)
wb.save('p2.xlsx')
PY
IMP=$(curl -s -b j -H 'X-QP: 1' --data-binary @p2.xlsx $U/api/products/import); echo "xlsx import: $IMP"
echo "$IMP" > import-xlsx.json
python3 -c 'import json,sys;d=json.load(open("import-xlsx.json"));print(d.get("added"),d.get("updated"))' | grep -q "^1 " && result import-xlsx-added OK || result import-xlsx-added "FAIL ($IMP)"

printf 'Name,Barcode,Sale price,Stock\nCSV Coffee,6281000000999,9.25,12\nMilk 1 L,6281000000031,6.5,\n' > p.csv
IMP2=$(curl -s -b j -H 'X-QP: 1' --data-binary @p.csv $U/api/products/import); echo "csv import: $IMP2"
echo "$IMP2" > import-csv.json
sleep 4
shot products-after
T=$(cat "$(ls *-products-after.txt)")
for w in "Web Tea" "CSV Coffee" "2.75" "6.50"; do echo "$T" | grep -q "$w" && result "screen-shows $w" OK || result "screen-shows $w" FAIL; done
curl -s -b j $U/api/products > products2.json
python3 - <<'PY' | tee products2.txt
import json
for p in json.load(open('products2.json')): print(p['name'], p['barcode'], p['price'], p['stock'])
PY

check backup-code "$(curl -s -b j -o b.db -w '%{http_code}' $U/api/backup)" 200
check backup-count "$(python3 -c 'import sqlite3;print(sqlite3.connect("b.db").execute("select count(*) from products").fetchone()[0])')" $((N+2))

# --- Whole app over the API (1.3.0) ------------------------------------------------
post() { curl -s -b j -H 'X-QP: 1' -H 'Content-Type: application/json' -d "$2" $U$1; }
grep -q "__META__\|__T__" page.html && result page-placeholders "FAIL (left in page)" || result page-placeholders OK
check meta-code "$(curl -s -b j -o meta.json -w '%{http_code}' $U/api/meta)" 200
check home-code "$(curl -s -b j -o home.json -w '%{http_code}' $U/api/home)" 200
P1=$(python3 -c 'import json;print(json.load(open("products2.json"))[0]["id"])')
QUOTE=$(post /api/sale/quote "{\"lines\":[{\"id\":$P1,\"qty\":2}],\"discount\":1,\"service\":10}"); echo "quote: $QUOTE"
echo "$QUOTE" | grep -q '"total"' && result quote OK || result quote "FAIL ($QUOTE)"
SALE=$(post /api/sale "{\"lines\":[{\"id\":$P1,\"qty\":2}],\"discount\":1,\"service\":10,\"method\":\"cash\"}"); echo "sale: $SALE"
SID=$(echo "$SALE" | python3 -c 'import json,sys;print(json.load(sys.stdin).get("id",""))' 2>/dev/null)
[ -n "$SID" ] && result sale OK || result sale "FAIL ($SALE)"
curl -s -b j "$U/api/sales" > sales.json
grep -q "\"id\":$SID" sales.json && result sales-list OK || result sales-list "FAIL ($(head -c 300 sales.json))"
curl -s -b j "$U/api/sale?id=$SID" > sale.json; echo "sale detail: $(head -c 300 sale.json)"
grep -q '"items"\|"lines"' sale.json && result sale-detail OK || result sale-detail "FAIL"
curl -s -b j -o sale.pdf "$U/api/sale/pdf?id=$SID"
[ "$(head -c 4 sale.pdf)" = "%PDF" ] && result sale-pdf OK || result sale-pdf "FAIL ($(head -c 200 sale.pdf))"
VOID=$(post /api/sale/void "{\"id\":$SID}"); echo "void: $VOID"
echo "$VOID" | grep -qi '"error"' && result void "FAIL ($VOID)" || result void OK
PARTY=$(post /api/party/save '{"name":"Web Customer","kind":"C","phone":"0500000000"}'); echo "party: $PARTY"
echo "$PARTY" | grep -qi '"error"' && result party-save "FAIL ($PARTY)" || result party-save OK
curl -s -b j "$U/api/parties?kind=C" | grep -q "Web Customer" && result parties-list OK || result parties-list FAIL
EXP=$(post /api/expense/save '{"amount":12.5,"category":"Rent","note":"web test"}'); echo "expense: $EXP"
echo "$EXP" | grep -qi '"error"' && result expense-save "FAIL ($EXP)" || result expense-save OK
curl -s -b j "$U/api/expenses" | grep -q "12.5" && result expenses-list OK || result expenses-list FAIL
check report-code "$(curl -s -b j -o report.json -w '%{http_code}' $U/api/report)" 200
check settings-code "$(curl -s -b j -o settings.json -w '%{http_code}' $U/api/settings)" 200
check settings-unauth "$(curl -s -o /dev/null -w '%{http_code}' $U/api/settings)" 401
check sale-no-header "$(curl -s -b j -o /dev/null -w '%{http_code}' -d '{}' $U/api/sale)" 403

# --- A4 invoice PDF, English then Arabic (page 1 rendered to a4-<lang>.png) ------------
post /api/settings '{"store_name":"Quantum Test Store","store_phone":"0112345678","store_address":"King Fahd Road, Riyadh","receipt_footer":"Thank you"}' >/dev/null
a4() { # $1 = lang tag
  local id
  id=$(post /api/sale "{\"lines\":[{\"id\":$P1,\"qty\":2},{\"id\":$(python3 -c 'import json;print(json.load(open("products2.json"))[1]["id"])'),\"qty\":1}],\"discount\":1,\"service\":10,\"method\":\"credit\",\"customer\":1}" | python3 -c 'import json,sys;print(json.load(sys.stdin).get("id",""))')
  curl -s -b j -D "a4-$1.headers" -o "a4-$1.pdf" "$U/api/sale/pdf?a4=1&id=$id"
  echo "A4 $1 (sale $id):"; tr -d '
' < "a4-$1.headers" | grep -iE "^HTTP|content-type|content-disposition"
  grep -q " 200" "a4-$1.headers" && result "a4-$1-code" OK || result "a4-$1-code" FAIL
  grep -qi "content-type: application/pdf" "a4-$1.headers" && result "a4-$1-type" OK || result "a4-$1-type" FAIL
  grep -qi "content-disposition: inline" "a4-$1.headers" && result "a4-$1-inline" OK || result "a4-$1-inline" "FAIL ($(grep -i disposition a4-$1.headers | tr -d '
'))"
  [ "$(head -c 4 a4-$1.pdf)" = "%PDF" ] && result "a4-$1-pdf" OK || result "a4-$1-pdf" FAIL
  pdftoppm -png -r 110 -f 1 -l 1 -singlefile "a4-$1.pdf" "a4-$1" && result "a4-$1-png" OK || result "a4-$1-png" FAIL
  pdfinfo "a4-$1.pdf" 2>/dev/null | grep -E "Pages|Page size"
}
setlang() { # $1 = settings label, $2 = language row label, $3 = language name
  tohome
  adb shell input swipe 540 1700 540 900 400; sleep 2
  tap "$1"; sleep 3
  tapscroll "$2"$'
'; sleep 2
  tap "$3"; sleep 3
}
# Store logo through the phone's picker (the web API does not take 'logo').
setlogo() {
  adb push "$GITHUB_WORKSPACE/assets/icon/icon.png" /sdcard/Download/shoplogo.png >/dev/null 2>&1     || adb push ../assets/icon/icon.png /sdcard/Download/shoplogo.png >/dev/null
  adb shell content call --method scan_volume --uri content://media --arg external_primary >/dev/null 2>&1
  sleep 3
  tohome
  adb shell input swipe 540 1700 540 900 400; sleep 2
  tap "Settings"; sleep 3
  tapscroll "Invoice logo"; sleep 5
  shot logo-picker
  # Photo picker: tap the first photo; DocumentsUI: tap the file by name.
  dump
  local b
  b=$(python3 - <<'PY2'
import re, xml.etree.ElementTree as ET
nodes = list(ET.parse('/tmp/ui.xml').iter('node'))
def centre(n):
    x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds'))); return f"{(x1+x2)//2} {(y1+y2)//2}"
for n in nodes:
    if 'shoplogo' in (n.get('text') or '') + (n.get('content-desc') or ''): print(centre(n)); raise SystemExit
for n in nodes:
    d = (n.get('content-desc') or '')
    if d.startswith('Photo') or d.startswith('Image') or 'photo taken' in d.lower(): print(centre(n)); raise SystemExit
PY2
)
  if [ -n "$b" ]; then adb shell input tap $b; sleep 3; else echo "logo: nothing to pick"; fi
  tap "Done" >/dev/null 2>&1 || tap "Add" >/dev/null 2>&1 || true
  sleep 3
  shot logo-set
  grep -q "Printed at the top of invoices" "$(ls *-logo-set.txt)" && result logo-set OK || result logo-set FAIL
}
setlogo
a4 en
setlang Settings Language "العربية"
a4 ar
shot a4-ar-app
setlang "الإعدادات" "اللغة" English

# Lockout: 5 wrong PINs, then even the right one waits a minute.
for i in 1 2 3 4 5; do curl -s -o /dev/null -H 'X-QP: 1' -d '{"pin":"111111"}' $U/api/login; done
check lockout "$(curl -s -o /dev/null -w '%{http_code}' -H 'X-QP: 1' -d "{\"pin\":\"$PIN\"}" $U/api/login)" 429

# --- 3. Switch off: no connection ----------------------------------------------------------
tohome
adb shell input swipe 540 1700 540 900 400; sleep 2
tap "Settings"; sleep 3
tapscroll "Web access"; sleep 3
tap "On: the computer" || tap "On"; sleep 3
shot web-off
curl -s -m 5 -o /dev/null $U/ && result off-refuses "FAIL (still answers)" || result off-refuses OK

adb logcat -d | grep -A 30 "FATAL EXCEPTION" > fatal.txt || true
adb forward --remove-all
echo "== fatal"; head -40 fatal.txt
echo "== summary"; cat summary.txt
