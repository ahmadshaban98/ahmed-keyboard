#!/bin/bash
# Installs the keyboard on the emulated phone, types with it, and takes pictures.
IME=krd.ahmed.keyboard/.AhmedKeyboardService
mkdir -p shots
shot() { sleep 2; adb exec-out screencap -p > "shots/$1.png"; }
ui() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb exec-out cat /sdcard/ui.xml > ui.xml; }
# Taps the middle of the element whose description, text or id is $1; $2 holds it for that many milliseconds.
tap() {
  for try in 1 2 3; do
    ui
    at=$(python3 - "$1" <<'P'
import re,sys,html
for n in re.findall(r'<node [^>]*>', open('ui.xml', encoding='utf8').read()):
    a = dict(re.findall(r'([\w-]+)="([^"]*)"', n))
    if sys.argv[1] in (html.unescape(a.get('content-desc','')), html.unescape(a.get('text','')), a.get('resource-id','').split('/')[-1]):
        x = list(map(int, re.findall(r'\d+', a['bounds']))); print((x[0]+x[2])//2, (x[1]+x[3])//2); break
P
)
    [ -n "$at" ] && break; sleep 1
  done
  [ -z "$at" ] && { echo "NOT FOUND: $1"; return; }
  if [ -n "$2" ]; then adb shell input swipe $at $at "$2"; else adb shell input tap $at; fi
}
# Keys are not in the uiautomator tree of the front window, so they are tapped by place: column 0-9 of 10, row 0-3.
size=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); W=${size%x*}
typed() { ui; python3 -c "
import re,html
t=re.findall(r'<node [^>]*resource-id=\"[^\"]*trial\"[^>]*>', open('ui.xml',encoding='utf8').read())
print('TYPED:', html.unescape(re.search(r'text=\"([^\"]*)\"', t[0]).group(1)) if t else 'field not found')"; }

# The same build that people get, signed here with a throwaway key.
T=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
"$T/zipalign" -f -p 4 Android/app/build/outputs/apk/release/app-release-unsigned.apk try.apk
keytool -genkeypair -keystore try.keystore -storepass android -keypass android -alias try -keyalg RSA -keysize 2048 -validity 30 -dname CN=try
"$T/apksigner" sign --ks try.keystore --ks-pass pass:android --key-pass pass:android try.apk
adb install -r try.apk || exit 1
adb shell settings put global hide_error_dialogs 1
adb shell settings put secure show_ime_with_hard_keyboard 1
for i in $(seq 1 20); do adb shell ime enable $IME | grep -q "now enabled" && break; sleep 3; done
adb shell ime set $IME
adb shell input keyevent HOME; sleep 20
adb logcat -c
adb shell am start -W -n krd.ahmed.keyboard/.SettingsActivity
shot settings
tap trial
shot keyboard
adb shell dumpsys window InputMethod | grep -E "mFrame|frame=|Frames:" | head -4
typed
keys() {
adb shell uiautomator dump --windows /sdcard/all.xml >/dev/null 2>&1; adb exec-out cat /sdcard/all.xml > shots/windows.xml
python3 - > keys.txt <<'P'
import re,html
for n in re.findall(r'<node [^>]*>', open('shots/windows.xml', encoding='utf8').read()):
    a = dict(re.findall(r'([\w-]+)="([^"]*)"', n))
    d = html.unescape(a.get('content-desc','') or a.get('text',''))
    if d: x = list(map(int, re.findall(r'\d+', a['bounds']))); print(d+'\t'+f'{(x[0]+x[2])//2} {(x[1]+x[3])//2}')
P
}
keys
echo "keys seen: $(wc -l < keys.txt)"
key() { at=$(awk -F'\t' -v k="$1" '$1==k{print $2; exit}' keys.txt); [ -z "$at" ] && { echo "NO KEY $1"; return; }; if [ -n "$2" ]; then adb shell input swipe $at $at "$2"; else adb shell input tap $at; fi; sleep 0.3; }
for k in س ل ا ڤ; do key "$k"; done; key ی 700; typed
key ژێبرن; typed
key "پیتێن دی"; shot shift; key س; typed
key "رێزا نوی"; key "ڤالاهی"; typed
key "هژمار"; shot numbers; key "هژمار"; key "ئیمۆجی"; shot emoji; key "ئیمۆجی"
key "زمانان هەلبژێرە"; shot languages; key "زمانان هەلبژێرە"
adb shell input keyevent BACK; sleep 1; tap trial; sleep 1
key "جۆرێ کیبۆردی هەلبژێرە"; shot kinds
adb shell input keyevent BACK; sleep 1; tap trial; sleep 1
key "وەرگێران"; GO=$(awk -F'\t' '$1=="جهێ هەردوو زمانان بگوهۆڕە"{print $2}' keys.txt)
adb shell input tap $((W-90)) ${GO#* }; shot translate-no-key
adb shell input keyevent BACK; adb shell cmd uimode night yes; sleep 2; tap trial; shot dark
adb shell input keyevent BACK; adb shell cmd uimode night no; sleep 2; tap trial; shot light-again
adb shell input keyevent BACK; adb shell cmd uimode night yes; sleep 2; tap trial; shot dark-again
# A made-up key: the request must reach Claude and come back as "wrong key".
adb shell cmd uimode night no; sleep 2; adb shell input keyevent BACK; sleep 1
adb shell input swipe $((W/2)) 1500 $((W/2)) 1100 300; sleep 1
tap claude_key; sleep 1; adb shell input text sk-ant-made-up; adb shell input keyevent BACK; sleep 1
tap "کلیلێ بپارێزە"; shot key-saved
adb shell input swipe $((W/2)) 800 $((W/2)) 2000 300; sleep 1
tap trial; sleep 1; keys; adb shell input tap $((W-90)) ${GO#* }; sleep 1; shot agree; keys
adb shell input tap $(awk -F'\t' '$1=="ئەز رازی مە"{print $2}' keys.txt); sleep 1; shot working; sleep 1; shot wrong-key; sleep 2; shot wrong-key-2
adb logcat -d -b crash | tail -40 > shots/crash.txt; echo "crash lines: $(wc -l < shots/crash.txt)"
