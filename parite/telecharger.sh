#!/usr/bin/env bash
# Récupère les captures d'un commit pour les images de parité (job « parite » de .github/workflows/parite.yml) :
# - attend (au plus ATTENTE_MAX s) que les runs Android et site du même commit soient terminés ;
# - télécharge leurs artefacts android-captures et web-captures ;
# - télécharge l'artefact iOS demo-barre-onglets-ios26 (non vide : > 200 ko) du run de demo.yml de ce commit s'il en a un, sinon du plus
#   récent run terminé de demo.yml (toute branche, toute conclusion) qui l'a encore.
# Rien ne fait échouer le script : une capture manquante devient « capture absente » dans l'image.
# Variables : GH_TOKEN, REPO (owner/nom), SHA, DOSSIER (défaut entree), ATTENTE_MAX (défaut 720).
set -uo pipefail
: "${REPO:?}" "${SHA:?}"
DOSSIER=${DOSSIER:-entree}
ATTENTE_MAX=${ATTENTE_MAX:-720}
mkdir -p "$DOSSIER/ios" "$DOSSIER/android" "$DOSSIER/site"

# Dernier run (id statut) du workflow $1 pour ce commit, ou rien.
dernier_run() {
  local out
  out=$(gh api "repos/$REPO/actions/workflows/$1/runs?head_sha=$SHA&per_page=10" \
    --jq '[.workflow_runs[] | select(.event != "workflow_run")] | sort_by(.run_started_at) | last | select(. != null) | "\(.id) \(.status)"' 2>/dev/null) || return 0
  echo "$out"
}

debut=$(date +%s)
declare -A RUN
for wf in android-demo.yml web-demo.yml; do
  while :; do
    r=$(dernier_run "$wf")
    ecoule=$(( $(date +%s) - debut ))
    if [ -n "$r" ] && [ "${r#* }" = "completed" ]; then RUN[$wf]=${r%% *}; echo "$wf : run ${RUN[$wf]} terminé"; break; fi
    if [ "$ecoule" -ge "$ATTENTE_MAX" ]; then
      echo "::warning::$wf : pas de run terminé pour $SHA après ${ecoule}s (${r:-aucun run})"
      [ -n "$r" ] && RUN[$wf]=${r%% *}
      break
    fi
    echo "$wf : ${r:-aucun run} — attente (${ecoule}s)"
    sleep 20
  done
done

telecharger() { # run, artefact, dossier
  [ -n "$1" ] || return 1
  gh run download "$1" -R "$REPO" -n "$2" -D "$3" && echo "$2 : téléchargé (run $1)"
}
telecharger "${RUN[android-demo.yml]:-}" android-captures "$DOSSIER/android" || echo "::warning::android-captures indisponible"
telecharger "${RUN[web-demo.yml]:-}" web-captures "$DOSSIER/site" || echo "::warning::web-captures indisponible"

# iOS : le run de ce commit d'abord, sinon le plus récent terminé qui a encore l'artefact.
ios_runs=$( {
  gh api "repos/$REPO/actions/workflows/demo.yml/runs?head_sha=$SHA&status=completed&per_page=5" --jq '.workflow_runs[].id'
  gh api "repos/$REPO/actions/workflows/demo.yml/runs?status=completed&per_page=30" --jq '.workflow_runs[].id'
} 2>/dev/null | awk '!vu[$0]++')
IOS=""
for id in $ios_runs; do
  n=$(gh api "repos/$REPO/actions/runs/$id/artifacts?name=demo-barre-onglets-ios26" --jq '[.artifacts[] | select(.expired == false and .size_in_bytes > 200000)] | length' 2>/dev/null || echo 0)
  if [ "${n:-0}" -gt 0 ]; then IOS=$id; break; fi
done
if [ -n "$IOS" ]; then
  telecharger "$IOS" demo-barre-onglets-ios26 "$DOSSIER/ios" || echo "::warning::artefact iOS illisible"
  echo "IOS_RUN=$IOS" >> "${GITHUB_ENV:-/dev/null}"
else
  echo "::warning::aucun artefact iOS demo-barre-onglets-ios26 disponible"
fi
# La vidéo iOS n'est pas utile ici.
find "$DOSSIER/ios" -name '*.mp4' -delete 2>/dev/null || true
find "$DOSSIER" -name '*.png' | sort
exit 0
