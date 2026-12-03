#!/bin/bash
# fx_selfcheck — pre-flight linter for fx-scripts (distilled lessons: quoting, session-vars, upload-verify, async-env)
PASS=0; FAIL=0
for f in "$@"; do
  [ -f "$f" ] || continue
  errs=""
  grep -q 'd @/tmp\|d @\$' "$f" && errs+="ok(payload-file) " || errs+="WARN:no-payload-file(quoting-risk) "
  grep -q 'setsid\|nohup' "$f" && errs+="ok(detached) "
  grep -qiE 'FORBIDDEN|invalid host' "$f" && errs+="INFO:host-retry-aware "
  grep -q 'FX[0-9]*_COMPLETE\|COMPLETE$\|_OK' "$f" && errs+="ok(completion-marker) " || errs+="FAIL:no-completion-marker "
  grep -qE '9125ce2e[a-f0-9]{30,}' "$f" && errs+="FAIL:HARDCODED-TOKEN(redact!) " || errs+="ok(token-hygiene) "
  if echo "$errs" | grep -q FAIL; then echo "❌ $f :: $errs"; FAIL=$((FAIL+1)); else echo "✅ $f :: $errs"; PASS=$((PASS+1)); fi
done
echo "SUMMARY: $PASS pass / $FAIL fail"
[ $FAIL -eq 0 ]
