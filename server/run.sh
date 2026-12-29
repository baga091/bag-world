#!/bin/bash
# Runs the world inside the container. Everything that must last is on the volume at /data, because the rest is new after every
# start. The game ends with 42 when nobody is here: then this ends too, the machine stops, and Fly.io wakes it for the next visitor.
W=/data/world; install -d -o bagworld -g bagworld /data $W /data/home /data/updates; rm -rf /game/updates; ln -s /data/updates /game/updates
trap 'touch $W/stop' TERM INT
fails=0
while :; do
  t=$SECONDS
  HOME=/data/home XDG_DATA_HOME=/data/home setpriv --reuid=bagworld --regid=bagworld --clear-groups /game/bagworld --headless -- server $W "${PORT:-7777}" "${UPDATES:-https://bagaworld.com/updates/}" --open --sleep="${SLEEP:-180}" &
  P=$!; wait $P; c=$?
  while kill -0 $P 2>/dev/null; do wait $P; c=$?; done # a signal ends the first wait early
  [ $c = 42 ] && exit 0
  if [ $((SECONDS - t)) -lt 10 ] && [ $c != 0 ]; then fails=$((fails + 1)); else fails=0; fi
  [ $fails -ge 5 ] && { echo "The world keeps failing to start"; exit 1; }
  sleep 1
done
