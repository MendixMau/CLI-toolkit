# gate_log.py: the one reading of a docs/progress/GATE-LOG.tsv run list that Stage 5 and Stage 6 share
# (bin/gate-check.sh stage5_cli_check and stage6_proof_check import it; no other caller).
#
# A deliberate break (a positive control: break the model, see the gate go red, restore it) is labelled
# control-<what>. RULE (independent re-review 2026-11-27): a control-labelled FAIL may be ignored only when a
# NEWER non-control run of the same gate PASSes after it (the model was restored and re-checked). Otherwise it
# counts: a control FAIL that is the newest run of its gate holds the stage red, in Stage 5 and in Stage 6
# alike. A control-labelled PASS proves nothing about the model and never counts as a PASS. Before this file
# the two gates disagreed: Stage 5 skipped every control row, Stage 6 skipped none, and the agent chose the
# label itself.
#
# Input: rows in file order (mendix-gate.sh only appends, so file order is time order), each a list of cells
# where [1] is the label, [2] the gate and [3] the result. Output: the same rows, minus the ignorable ones.
import re


def is_control(label):
    return re.match(r"^control[-_]", label or "", re.I) is not None


def effective_runs(rows):
    keep = []
    for i, c in enumerate(rows):
        if not is_control(c[1]):
            keep.append(c)
            continue
        if c[3].upper() == "PASS":
            continue
        restored = any(not is_control(d[1]) and d[2] == c[2] and d[3].upper() == "PASS" for d in rows[i + 1:])
        if not restored:
            keep.append(c)
    return keep
