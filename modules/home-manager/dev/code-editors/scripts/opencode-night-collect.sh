# shellcheck shell=bash
# Runs inside the sandbox: packs everything the agent did into a bundle
git add -A
git diff --cached --quiet || git commit -q --no-verify -m "$SUBJECT"
[[ $(git rev-parse HEAD) == "$BASE" ]] || git bundle create -q /out/result.bundle "$BASE..HEAD"
