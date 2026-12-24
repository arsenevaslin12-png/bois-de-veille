#!/usr/bin/env bash
# syntaxe.sh : vérifie les scripts modifiés depuis le dernier commit
source "$(dirname "$0")/local.sh"
for f in ${@:-$(git diff --name-only HEAD -- . ; git ls-files -o --exclude-standard -- .)}; do case "$f" in *.gd) f="${f#jeu/}"; [ -f "$f" ] && timeout 60 "$G" --headless --path . --check-only --script "res://$f" 2>&1 | grep -A1 "Parse Error\|SHADER ERROR" | grep -v "Could not \(parse\|resolve\)\|^--" | sed "s#^#$f #" | head -6 || true;; esac; done
echo syntaxe vérifiée
