#!/usr/bin/env bash
# Deux copies, une phrase lue par la voix de Windows à la place du micro.
source "$(dirname "$0")/local.sh"
if [[ ! -f "$S/phrase.wav" ]]; then
  powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Speech; \$v=New-Object System.Speech.Synthesis.SpeechSynthesizer; \$v.GetInstalledVoices() | %{ \$_.VoiceInfo } | ?{ \$_.Culture.Name -like 'fr*' } | select -First 1 | %{ \$v.SelectVoice(\$_.Name) }; \$v.SetOutputToWaveFile('$S/phrase.wav'); \$v.Speak('Venez voir par ici, il y a des traces dans la neige.'); \$v.Dispose()"
fi
lancer() {
  timeout 230 "$G" --headless --audio-driver Dummy --max-fps 90 --path . --log-file "$S/micro-$1-godot.log" \
    --script res://outils/micro_essai.gd -- "--micro-essai=$1" "--sortie=$S" "--phrase=$S/phrase.wav" > "$S/micro-$1.log" 2>&1
}
code=0
lancer hote & hote=$!
lancer invite || code=$?
wait "$hote" || code=$?
for r in hote invite; do echo "=== $r"; afficher "$S/micro-$r.log"; grep -q "BILAN $r erreurs=0" "$S/micro-$r.log" || code=1; done
if grep -Eq 'RATÉ|SCRIPT ERROR|ERROR: ' "$S/micro-hote.log" "$S/micro-invite.log"; then exit 1; fi
exit "$code"
