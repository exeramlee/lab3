#!/bin/bash
# Допоміжні команди для керування емулятором: tap X Y | text STR | shot NAME | key CODE | swipe x1 y1 x2 y2
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
case "$1" in
 tap) "$ADB" shell input tap "$2" "$3";;
 text) "$ADB" shell input text "$2";;
 key) "$ADB" shell input keyevent "$2";;
 swipe) "$ADB" shell input swipe "$2" "$3" "$4" "$5" 400;;
 shot) "$ADB" exec-out screencap -p > "$2";;
esac
