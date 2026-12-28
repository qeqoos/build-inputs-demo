#!/usr/bin/env bash
# Compare the standard check with the build-inputs check and write a table to the run page.
#   check.sh <artifact> <owner/repo> <workflow file> [owner/repo@ref=<sha> ...]
# Extra arguments are actions the consumer vouches for. The script fails if the decision is wrong:
# an artifact with the canary must be rejected BECAUSE of the changed action, a clean one accepted.
set -uo pipefail
ART=$1 REPO=$2 WF=$3; shift 3
TOOL=${TOOL:-tool}
allow=(); for x in "$@"; do allow+=(--allow "$x"); done

if grep -q CANARY "$ART"; then attacked=yes; else attacked=no; fi

if gh attestation verify "$ART" -R "$REPO" --signer-workflow "$REPO/.github/workflows/$WF" > /dev/null; then
  std=PASS; else std=FAIL; fi

out=$(python3 -B "$TOOL/verify/verify_release.py" "$ART" --repo "$REPO" --workflow "$WF" ${allow[@]+"${allow[@]}"}); rc=$?
echo "$out"
case $rc in 0) ours=ACCEPT ;; 1) ours=REJECT ;; *) ours=ERROR ;; esac

ok=no
[ $std = PASS ] && [ $attacked = no ] && [ $ours = ACCEPT ] && ok=yes
[ $std = PASS ] && [ $attacked = yes ] && [ $ours = REJECT ] && grep -q 'lab-action@v1: tree .* not allowed' <<< "$out" && ok=yes

{
  echo "## $WF"
  echo "| Check | Result |"
  echo "| --- | --- |"
  echo "| Injected code in the artifact | **$attacked** |"
  echo "| Standard SLSA provenance | $std |"
  echo "| Provenance + build-inputs | **$ours** |"
  echo "| Decision is correct | $ok |"
  echo
  echo '```'; echo "$out"; echo '```'
} >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"
[ $ok = yes ]
