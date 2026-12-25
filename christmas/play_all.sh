#!/bin/bash
# Plays the twelve scripts of Christmas in the running Energy Editor, one after another (WSL).
# First: Help > AI port on. One only: play_all.sh 6
cd "$(dirname "$0")" || exit 1
TOKEN=$(head -1 /mnt/c/LIB_MCP/devtoken_8773.txt | tr -d '\r\n')
CURL=/mnt/c/Windows/System32/curl.exe
for f in $(printf '%s\n' [0-9][0-9]_*.txt); do
   if [ -n "$1" ] && [ "${f:0:2}" != "$(printf %02d "$1")" ]; then continue; fi
   long=$(sed -n 's/^put \([0-9.]*\) into tLong$/\1/p' "$f")
   echo "$f"
   answer=$("$CURL" -s -m 15 -H "X-Token: $TOKEN" --data-binary @- http://127.0.0.1:8773/run < "$f")
   case "$answer" in ERROR*|"") echo "$answer"; echo "Stopped: is the AI port on?"; exit 1;; esac
   sleep "$(echo "$long + 0.6" | bc)"
done
