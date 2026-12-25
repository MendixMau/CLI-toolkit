# copy-check: captured, not hand-written

`shell-before.mxunit.gz`, `shell-after.mxunit.gz`: one model unit (a page layout with its menu) of a finished build on Mendix
11.18 (CLI 0.9.0-beta), as git held it before and after a findings row; gzipped, and the app name in it replaced by another of the same length. The row took the captions
`Main menu`, `Sign in` and `Register` out of this unit. Read by `tests/wave2/test-test-noise.sh`; the test lines that assert
the old caption are planted there.
