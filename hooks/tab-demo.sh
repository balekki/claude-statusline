#!/bin/bash
# Plays each animated tab style for a few seconds in the current Terminal tab.
A=~/.claude/hooks/tab-anim.sh; T=$(tty); s=$(date +%s)
for st in moon clock eq star; do
  case $st in moon) n="1 · Ay döngüsü";; clock) n="2 · Tıkır tıkır saat";; eq) n="3 · Ekolayzır";; star) n="4 · Kayan yıldız";; esac
  clear; printf '\n\n   \033[38;5;180m%s\033[0m\n\n   Sekme başlığına bak ↑  (çalışıyor)\n' "$n"
  bash $A "$T" $st work WhatIfVerse $s $$ & p=$!; sleep 6; kill $p
  printf '   … izin bekliyor\n'
  bash $A "$T" $st perm WhatIfVerse $s $$ & p=$!; sleep 3; kill $p
done
clear; printf '\n\n   Bitti. Bu pencereyi kapatabilirsin.\n'; printf '\033]0;%s\007' "Demo bitti"
