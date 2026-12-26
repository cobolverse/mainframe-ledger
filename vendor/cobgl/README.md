# vendor/cobgl

`src/` is [cobolverse/cobgl](https://github.com/cobolverse/cobgl)'s `src/` at the commit in
`COMMIT`: main after PR 10, which made PIC 9V99 decimals exact on every back end. It is
copied rather than fetched so that the page runs from a plain file server with no build.

To move to a newer cobgl, copy its `src/` here, put its commit in `COMMIT`, and run
`python3 tools/proofs.py`, which fails if GnuCOBOL and cobgl stop agreeing.
