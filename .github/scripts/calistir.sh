#!/bin/bash
# Ortam: EXT (dil uzantisi). Kod: $GITHUB_WORKSPACE/calistir/kod.$EXT
set -u
W=/tmp/is; rm -rf "$W"; mkdir -p "$W"
cp "$GITHUB_WORKSPACE/calistir/kod.$EXT" "$W/" || { echo "kod dosyasi yok" > /tmp/cikti.txt; echo 127 > /tmp/kod.txt; exit 0; }
cd "$W"
OUT=/tmp/cikti.txt; : > "$OUT"; echo 0 > /tmp/kod.txt
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy MPLBACKEND=Agg DEBIAN_FRONTEND=noninteractive
need(){ command -v "$1" >/dev/null 2>&1 || { echo "[kuruluyor: $2]" >> "$OUT"; sudo apt-get update -qq >/dev/null 2>&1; sudo apt-get install -y -qq $2 >/dev/null 2>&1; }; }
rc(){ echo "$1" > /tmp/kod.txt; }
derle(){ "$@" >> "$OUT" 2>&1 || { rc $?; return 1; }; }
calistir(){ timeout 90 "$@" >> "$OUT" 2>&1; r=$?; [ $r -eq 124 ] && echo "[90 saniye doldu, durduruldu]" >> "$OUT"; rc $r; }

case "$EXT" in
  py)
    need python3 python3
    for i in 1 2 3 4 5 6 7 8; do
      timeout 90 python3 kod.py > /tmp/o.txt 2>&1; r=$?
      m=$(grep -oE "No module named '[A-Za-z0-9_]+" /tmp/o.txt | head -1 | sed "s/No module named '//")
      if [ -n "$m" ] && [ "$i" -lt 8 ]; then
        case "$m" in cv2) p=opencv-python-headless;; PIL) p=pillow;; sklearn) p=scikit-learn;; yaml) p=pyyaml;; bs4) p=beautifulsoup4;; dotenv) p=python-dotenv;; *) p=$m;; esac
        echo "[pip kuruluyor: $p]" >> "$OUT"
        pip install -q --break-system-packages "$p" >> "$OUT" 2>&1 || pip install -q "$p" >> "$OUT" 2>&1
        continue
      fi
      break
    done
    [ "$r" -eq 124 ] && echo "[90 saniye doldu, durduruldu]" >> "$OUT"
    cat /tmp/o.txt >> "$OUT"; rc $r ;;
  c)    need gcc gcc;  derle gcc -O2 -o prog kod.c -lm && calistir ./prog ;;
  cpp)  need g++ g++;  derle g++ -std=c++17 -O2 -o prog kod.cpp && calistir ./prog ;;
  java)
    need javac default-jdk-headless
    cls=$(grep -oE 'public[[:space:]]+(final[[:space:]]+)?class[[:space:]]+[A-Za-z0-9_]+' kod.java | head -1 | awk '{print $NF}')
    [ -z "$cls" ] && cls=Main
    mv kod.java "$cls.java"
    derle javac "$cls.java" && calistir java "$cls" ;;
  cs)
    need dotnet dotnet-sdk-8.0
    dotnet new console -o app --force >/dev/null 2>&1; cp kod.cs app/Program.cs; cd app
    derle dotnet build -v q -nologo && calistir dotnet run --no-build ;;
  go)   need go golang-go; calistir go run kod.go ;;
  rs)   need rustc rustc; derle rustc -O -o prog kod.rs && calistir ./prog ;;
  js)   need node nodejs; calistir node kod.js ;;
  rb)   need ruby ruby;   calistir ruby kod.rb ;;
  php)  need php php-cli; calistir php kod.php ;;
  sh)   calistir bash kod.sh ;;
  lua)  need lua5.4 lua5.4; calistir lua5.4 kod.lua ;;
  pl)   need perl perl;   calistir perl kod.pl ;;
  *)    echo "Bu dil desteklenmiyor: $EXT" >> "$OUT"; rc 2 ;;
esac
exit 0
