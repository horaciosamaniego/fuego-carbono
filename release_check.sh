#!/usr/bin/env bash
# release_check.sh: checks before making the repository public and cutting a Zenodo release.
# Changes nothing. Run from the repository root:  bash release_check.sh
set -u
fail=0; warn=0
ok()   { printf '  [ok]    %s\n' "$1"; }
bad()  { printf '  [FAIL]  %s\n' "$1"; fail=$((fail + 1)); }
note() { printf '  [check] %s\n' "$1"; warn=$((warn + 1)); }

[ -d .git ] && [ -d R ] || { echo "Run this from the root of the fuego-carbono repository."; exit 2; }

echo "1. Git state"
if [ -z "$(git status --porcelain)" ]; then ok "working tree clean"; else bad "uncommitted changes (git status)"; fi
git fetch -q origin 2>/dev/null
branch=$(git rev-parse --abbrev-ref HEAD)
if [ "$(git rev-parse HEAD)" = "$(git rev-parse "origin/$branch" 2>/dev/null)" ]; then
  ok "$branch matches origin/$branch"
else
  bad "$branch differs from origin/$branch: pull or push first"
fi

echo "2. Release files"
for f in LICENSE CITATION.cff .zenodo.json README.md; do
  if git ls-files --error-unmatch "$f" >/dev/null 2>&1; then ok "$f committed"; else bad "$f missing or not committed"; fi
done
if python3 -m json.tool .zenodo.json >/dev/null 2>&1; then ok ".zenodo.json is valid JSON"; else bad ".zenodo.json is not valid JSON (Zenodo would reject the release)"; fi
zj=$(python3 - <<'EOF' 2>&1
import json, re
m = json.load(open(".zenodo.json", encoding="utf-8"))
probs = []
for i, c in enumerate(m.get("creators", [])):
    for k in c:
        if k not in {"name", "affiliation", "orcid", "gnd", "type"}:
            probs.append(f"creator {i + 1}: unknown key '{k}' (keys are lowercase: name, affiliation, orcid)")
    o = c.get("orcid")
    if o is not None and not re.fullmatch(r"\d{4}-\d{4}-\d{4}-\d{3}[\dX]", o):
        probs.append(f"creator {i + 1}: ORCID '{o}' must look like 0000-0002-1825-0097, no spaces")
lic = m.get("license")
if isinstance(lic, str) and lic != lic.lower():
    probs.append(f"license '{lic}' should be lowercase, e.g. 'mit'")
print("\n".join(probs))
EOF
)
if [ -z "$zj" ]; then ok ".zenodo.json fields look right"; else bad ".zenodo.json fields:"; echo "$zj" | sed 's/^/            /'; fi
if git ls-files --error-unmatch renv.lock >/dev/null 2>&1; then ok "renv.lock committed"; else note "no renv.lock: run renv::snapshot() so package versions are archived"; fi

echo "3. Size and data"
big=$(git ls-files -z | xargs -0 du -k 2>/dev/null | awk '$1 > 51200 {print $2 " (" int($1/1024) " MB)"}')
if [ -z "$big" ]; then ok "no tracked file over 50 MB"; else bad "large tracked files:"; echo "$big" | sed 's/^/            /'; fi
total=$(git ls-files -z | xargs -0 du -ck 2>/dev/null | tail -1 | awk '{print int($1/1024)}')
ok "tracked files total about ${total} MB"
raw=$(git ls-files data/raw data/processed | grep -v '\.gitkeep$' | head -5)
if [ -z "$raw" ]; then ok "no raw or processed data tracked"; else bad "data files are tracked:"; echo "$raw" | sed 's/^/            /'; fi

echo "4. Personal details and secrets (current files)"
pat='@gmail\.com|password[[:space:]]*[:=]|api[_-]?key[[:space:]]*[:=]|secret[[:space:]]*[:=]|ghp_[A-Za-z0-9]{20,}'
hits=$(git grep -n -I -i -E "$pat" -- . ':(exclude)*.bib' ':(exclude)release_check.sh' | head -10)
if [ -z "$hits" ]; then ok "nothing found"; else bad "check these lines:"; echo "$hits" | sed 's/^/            /'; fi

echo "5. Personal details and secrets (whole history: it becomes public too)"
hist=$(git rev-list --all | xargs -n 50 git grep -l -I -i -E "$pat" 2>/dev/null \
       | grep -v -E '\.bib$|release_check\.sh$' | sed 's/^[0-9a-f]*://' | sort -u | head -10)
if [ -z "$hist" ]; then ok "nothing found in any commit"; else note "found in past commits (files):"; echo "$hist" | sed 's/^/            /'; fi
envs=$(git log --all --name-only --format= | grep -E '(^|/)\.env$|credentials|\.Renviron$' | sort -u)
if [ -z "$envs" ]; then ok "no .env, .Renviron or credentials file ever committed"; else bad "ever committed:"; echo "$envs" | sed 's/^/            /'; fi

echo "6. What the release archive (and Zenodo) will contain"
if git ls-files --error-unmatch .gitattributes >/dev/null 2>&1; then ok ".gitattributes committed"; else bad ".gitattributes missing or not committed (export-ignore rules only work once committed)"; fi
in_arch=$(git archive HEAD | tar -t 2>/dev/null)
n_ms=$(printf '%s\n' "$in_arch" | grep -c '^manuscript/')
if [ "$n_ms" -eq 0 ]; then ok "manuscript/ is left out of the archive"; else bad "manuscript/ is in the archive ($n_ms paths)"; fi
echo "            top level of the archive: $(printf '%s\n' "$in_arch" | cut -d/ -f1 | sort -u | tr '\n' ' ')"
if git ls-files --error-unmatch manuscript >/dev/null 2>&1 || [ -n "$(git ls-files manuscript | head -1)" ]; then
  note "manuscript/ is still in the repository: once public, anyone can read it and its history"
fi

echo "7. Content"
if grep -q "SSP1-2.6" README.md; then ok "README mentions SSP1-2.6"; else note "README does not mention SSP1-2.6 (scenarios out of date?)"; fi
n=$(git grep -c -I "TODO" -- README.md R | awk -F: '{s += $2} END {print s + 0}')
note "$n TODO markers in README.md and R/ (fine if intended)"

echo
if [ "$fail" -gt 0 ]; then echo "$fail problem(s) to fix before releasing."; exit 1; fi
echo "Ready ($warn item(s) to look at). Next, in this order:"
cat <<'EOF'
  a. zenodo.org > log in with GitHub > Settings > GitHub > "Sync now"
  b. gh repo edit horaciosamaniego/fuego-carbono --visibility public --accept-visibility-change-consequences
  c. on Zenodo's GitHub page, switch fuego-carbono ON
  d. gh release create v1.0.0 --target main --title "v1.0.0: code as submitted to Global Change Biology" \
        --notes "Code and outputs for the submitted manuscript."
  e. after a minute or two, open the record from Zenodo's GitHub page and copy the version DOI
EOF
