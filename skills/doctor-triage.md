# doctor is red: find out what kind of red before you change anything

**Applies to:** any machine on which `bin/doctor.sh` prints FAIL or WARN
**Purpose:** three things look the same in the report: my machine is wrong, the check is wrong, this does not matter here. Each needs another answer.

**When:** a FAIL or WARN that you are about to fix, to wave away, or to ask a colleague about.

**What went wrong (2026-09).** Four people spent an afternoon on one report. The first answer, two minutes in, was "install another Studio Pro". That could not help: the file that
"could not run" was a Linux program on a Mac. One command would have shown it. Meanwhile one colleague worked on with two FAILs that did not matter for him, and nobody else knew which two.

## 1. Look at the machine, not at the message

A missing program, a program for another system and one for another processor give nearly the same line.

```bash
<toolkit>/bin/doctor.sh <project> 2>&1 | tee /tmp/doctor.txt    # the whole report, not --quick
uname -sm                                                      # the machine that RUNS this
ls -l "<the path that doctor printed>"; file "<the same path>"  # is it there, and for which system is it
mendix toolchain list                                          # which MxBuild versions the CLI sees
```

**Is this the machine you mean?** In a container, a virtual machine or a cloud session every finding is about *that* system. It says nothing about the laptop beside it.

**Done when** for each red line you can say: the path that was looked at, whether it exists, and what `file` says. "The report says so" is not an answer.

## 2. Which kind

| Kind | You see | Do |
|---|---|---|
| The machine | the path is not there, or is for another system | fix it (step 4) |
| The check | the message is about the checker: "cannot read", "cannot resolve", "no answer within N s" | leave the machine alone. Repeat it by hand; if the thing itself works, it is a fault of the toolkit: `upstream-feedback.md` |
| Not here | what is missing is not needed for your work, or another program does it | write down why, change nothing |

*Failure: doctor's own test once copied a model wrongly and then reported "the gate cannot read the error file". People checked their Studio Pro, their Java and their model. The gate was fine.*

## 3. Does it stop you

Ask for each line: what does this check protect (doctor's own note says it); is that needed for the **next** thing you do; does something else give the same certainty? Not needed, or covered by something else: it does not stop you.

**One kind always stops you:** anything that would let a gate skip without saying so, or read a broken model as clean. A gate that cannot fail is worse than no gate, because people count on it.

## 4. Fixes on the Mendix CLI route

| Red | Fix |
|---|---|
| no `mendix`, or not the pinned version | `ham/INSTALL-CLI.md`. An old copy in `~/Mendix/engine/` wins over a new install; `bin/mendix-bin.sh` prints the one that is used |
| no JDK of the right version | `bin/mendix-java.sh` says what the app needs (Mendix 11.18: Java 25) |
| no MxBuild | Linux: `mendix toolchain download <version>`. macOS and Windows: it comes with Studio Pro of that version |
| a Linux program on macOS or Windows | `bin/mendix-linux` runs the CLI in a container |
| several on Linux | `bin/doctor.sh --install <project>` prints its plan first. Installing needs a yes |

## 5. Write it down

In `PROJECT.md` or the session note, with the toolkit commit and the output of `uname -sm`: **one line per red line**, `stops us`, `does not stop us, because ...` or `accepted by <who>, because ...`. The report ends with its numbers, `N to sort out, M worth reading`:
your list has N + M lines. A line that you did not mention is not fine, it is forgotten.

Related: `tool-output-is-not-ground-truth.md`, `speed-setup.md`, `cloud-dev-environment.md`.
