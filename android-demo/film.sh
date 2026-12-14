#!/usr/bin/env bash
# Film de la démo Android sur l'émulateur (job « film-android ») : installe l'APK de debug, filme ~25 s pendant que
# les états s'enchaînent comme dans le test iOS (repos → clavier + « Bonjour Fuzti » → feuille Configurer → Terminé →
# envoi, Stop, message en file → Stop → croix), puis récupère android-film.mp4.
# Les éléments sont trouvés par leur description d'accessibilité (uiautomator dump), sinon par coordonnées.
set -uo pipefail
APK=${1:?chemin de l APK}
SORTIE=${2:-film}
mkdir -p "$SORTIE"
PKG=com.fuzti.app.natif.demo

adb wait-for-device
adb install -r -g "$APK"
adb shell settings put system screen_off_timeout 600000 || true
adb shell cmd uimode night yes || true
adb shell am start -W -n "$PKG/com.fuzti.app.natif.demo.MainActivity"
sleep 4

# Centre (x y) du premier nœud dont content-desc ou text commence par $1.
trouver() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || return 1
  adb shell cat /sdcard/ui.xml 2>/dev/null | python3 -c '
import re, sys
cible = sys.argv[1]
xml = sys.stdin.read()
for m in re.finditer(r"<node [^>]*>", xml):
    n = m.group(0)
    d = re.search(r"content-desc=\"([^\"]*)\"", n); t = re.search(r" text=\"([^\"]*)\"", n)
    if any(v and v.group(1).startswith(cible) for v in (d, t)):
        b = re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", n)
        if b:
            x1, y1, x2, y2 = map(int, b.groups()); print((x1 + x2) // 2, (y1 + y2) // 2); break
' "$1"
}
toucher() { # $1 = description ; $2 $3 = coordonnées de repli (fraction de l écran, en millièmes)
  local p; p=$(trouver "$1")
  if [ -z "$p" ]; then
    local taille; taille=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)
    local w=${taille%x*} h=${taille#*x}
    p="$(( w * $2 / 1000 )) $(( h * $3 / 1000 ))"
    echo "repli pour « $1 » : $p"
  fi
  adb shell input tap $p
}
taper() { adb shell input text "$(printf '%s' "$1" | sed 's/ /%s/g')"; }

adb shell screenrecord --bit-rate 6000000 --time-limit 40 /sdcard/film.mp4 &
REC=$!
sleep 3                                   # repos
toucher "Parle à Fuzti" 500 905; sleep 2   # clavier ouvert
taper "Bonjour Fuzti"; sleep 3
toucher "Configurer" 300 640; sleep 3      # feuille Configurer
toucher "Terminé" 500 930; sleep 2
toucher "Envoyer" 900 640; sleep 2         # réponse en cours : Stop
taper "Et pour demain ?"; sleep 1
toucher "Mettre en file" 900 640; sleep 4  # message en file
toucher "Arrêter la réponse" 900 640; sleep 2
toucher "Retirer de la file" 900 560; sleep 2
adb shell input keyevent KEYCODE_BACK; sleep 2
adb shell pkill -INT screenrecord || true
wait "$REC" 2>/dev/null || true
sleep 2
adb pull /sdcard/film.mp4 "$SORTIE/android-film.mp4"
adb exec-out screencap -p > "$SORTIE/android-film-fin.png" || true
ls -la "$SORTIE"
test -s "$SORTIE/android-film.mp4"
