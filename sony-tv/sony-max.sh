#!/bin/sh
# Sony Bravia (Android TV / Google TV) entschlacken – POSIX sh, läuft in iSH
# Aufruf: [PORT=xxxxx] sh sony-max.sh <IP>   (PORT bei kabellosem Debugging)   Rückgängig: ... <IP> restore
IP="${1:?IP fehlt}"; D="$IP:${PORT:-5555}"; LOG=~/sony-disabled.txt
STREAMING=0   # 1 = auch vorinstallierte Streaming-Apps deaktivieren
ASSISTANT=1   # 0 = Google Assistant behalten (Mikrofon-Taste)
adb connect "$D" >/dev/null; adb -s "$D" get-state >/dev/null 2>&1 || { echo "Keine Verbindung"; exit 1; }
S="adb -s $D shell"
if [ "${2:-}" = restore ]; then
  for p in $(cat "$LOG"); do $S pm enable "$p" >/dev/null && echo "aktiviert: $p"; done
  for k in window_animation_scale transition_animation_scale animator_duration_scale; do $S settings put global $k 1; done
  rm -f "$LOG"; echo FERTIG; exit 0
fi
PKGS="
com.sony.dtv.sonyselect com.sony.dtv.promos com.sony.dtv.interactivetvutil com.sony.dtv.photosharingplus
com.sony.dtv.smarthelp com.sony.dtv.helpviewer com.sony.dtv.demomode com.sony.dtv.watchtvrecommendation
com.sony.dtv.bravialifehack com.sony.dtv.feedback tv.samba.ssm com.sony.dtv.sambaservice
com.google.android.tvrecommendations com.google.android.leanbacklauncher.recommendations
com.google.android.feedback com.google.android.partnersetup com.google.android.play.games
com.google.android.videos com.google.android.youtube.tvmusic com.google.android.marvin.talkback
com.google.android.backdrop com.google.android.apps.tv.dreamx com.google.android.tv.bugreportsender
com.google.android.syncadapters.calendar com.google.android.syncadapters.contacts
com.android.printspooler com.android.bips com.android.bookmarkprovider com.android.gallery3d
com.android.dreams.basic com.android.dreams.phototable com.android.musicfx com.android.egg
com.android.wallpaperbackup com.android.wallpaper.livepicker com.android.traceur com.android.hotspot2"
[ "$ASSISTANT" = 1 ] && PKGS="$PKGS com.google.android.katniss com.google.android.speech.pumpkin"
[ "$STREAMING" = 1 ] && PKGS="$PKGS com.amazon.amazonvideo.livingroom com.spotify.tv.android com.disney.disneyplus com.facebook.katana com.google.android.youtube.tvkids com.rakuten.tv com.deezer.android.tv"
ON="$($S pm list packages -e | sed 's/package://' | tr -d '\r')"
for p in $PKGS; do
  # Schutz: TV-Tuner, Eingänge, Einstellungen, Launcher, Google-Dienste nie anfassen
  case "$p" in *tvx*|*tvinput*|*settings*|*launcher|*launcherx|com.google.android.gms*|com.android.vending) continue;; esac
  echo "$ON" | grep -qx "$p" || { echo "-- übersprungen: $p"; continue; }
  $S pm disable-user --user 0 "$p" | grep -q disabled && { echo "OK  $p"; echo "$p" >> "$LOG"; } || echo "!!  $p"
done
for k in window_animation_scale transition_animation_scale animator_duration_scale; do $S settings put global $k 0; done
$S settings put global wifi_scan_always_enabled 0
$S settings put global ble_scan_always_enabled 0
echo "FERTIG – Liste: $LOG. TV jetzt neu starten: adb -s $D reboot"
