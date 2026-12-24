# test-plan.sh — where the test plan is. ONE answer, sourced by artifact-check.sh, obligation-check.sh, gate-check.sh and
# plan-render.sh (project-bin/journeys-run.js planPath() is the same rule in the project; keep them equal).
#
# The plan is docs/progress/TEST-PLAN.md. Until 2026-12-23 the Stage 4 opt-in row `test-plan` promised
# architecture/test-plan.md or docs/test-plan.md while every reader opened docs/progress/TEST-PLAN.md, so an agent wrote
# the plan twice or chased "no docs/progress/TEST-PLAN.md" with the plan right there. A plan at an old path is still read
# when there is none at the new one, so a project does not turn PENDING after a sync; its artifact line says to move it.
# Only a plan with test rows counts there (a table with a Module or an Id column, what the readers map ids with): the
# old opt-in was often prose, and prose is not the plan Stage 5 owes.
MXTK_TEST_PLAN="docs/progress/TEST-PLAN.md"
MXTK_TEST_PLAN_OLD="architecture/test-plan.md docs/test-plan.md"

# mxtk_test_plan_file <project-root> → prints the plan's path, relative to the root; 1 and nothing when there is none.
mxtk_test_plan_file() {
  local p
  [ -f "$1/$MXTK_TEST_PLAN" ] && { printf '%s' "$MXTK_TEST_PLAN"; return 0; }
  for p in $MXTK_TEST_PLAN_OLD; do
    [ -s "$1/$p" ] && awk -F'|' '
      !/^[ \t]*\|/ { t = 0; next }
      !t { t = 1; for (i = 2; i < NF + 1; i++) { h = tolower($i); gsub(/[ \t\r`*]/, "", h); if (h ~ /^(id|modules?)$/) { f = 1; exit } } }
      END { exit !f }' "$1/$p" && { printf '%s' "$p"; return 0; }
  done
  return 1
}
