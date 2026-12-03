# Merge the CVS-mirror and Debian-based histories into one clean master

**Done:** 2026-06-10 (William Emerison Six <billsix@gmail.com> decided the three points
under "Decisions")

## What was asked

The repository had two git histories with no common ancestor: 74 commits mirrored from
upstream's CVS, from the 2003 Savannah import (`8f8c19e`) to `release epix-1.2.22`
(`c4bc237`); and a `master` that started from three Debian release tarballs (1.2.18,
1.2.19, 1.2.22) and carried all the modern work (Meson, the C++ standard bump, the
Python bindings). The goal was one `master` with the CVS history underneath the modern
work, and the same final tree.

## What made it possible

The Debian 1.2.22 tree and the CVS 1.2.22 tip `c4bc237` differed in six files only, all
present in the CVS tree alone: generated artifacts that Debian strips
(`doc/manual-stamp`, `doc/manual.pdf.gz`, `doc/manual.ps.gz`, `doc/manual_src.tar.gz`,
`samples/sample-stamp`, `samples/sample_src.tar.gz`). Every other tracked file was
byte-identical, and no modern commit touched those six paths. So `c4bc237` was the graft
point.

## What was done

1. A safety tag was put on the old tip.
2. One commit on top of `c4bc237` removed the six generated files, making its tree
   identical to the Debian 1.2.22 tree: `fdf2165`, "Drop generated doc/sample artifacts
   (not tracked going forward)".
3. The modern commits were replayed onto it with `git rebase --rebase-merges --onto`,
   which kept the four topic-branch merges (`meson`, `normalizeDirectoryStructure`,
   `C++17modernization`, `pythonBindingsAndNotebooks`; the first is `9ed4373`, the last
   `c70fa80`).
4. The four topic branches were deleted.

The three "from debian" commits are no longer in the history. The replay gave every
modern commit a new id; the ids this document used to cite for the old tip, the old
branch tips and the Debian imports named commits that the rewrite, by design, removed,
and they are not repeated here. The safety tag has since been dropped.

## Decisions

1. Keep the four topic-branch merges (`--rebase-merges`) instead of flattening them.
2. Delete the four topic branches afterwards.
3. The maintainer does every push; the rewritten `master` needed a force-push to both
   remotes.

## Verification, at the time

- `git diff` between the safety tag and the new `master` was empty.
- `8f8c19e` was an ancestor of `master`; `master` had 115 commits (74 from CVS, the
  graft commit, 40 modern).
- The rebase had no conflicts.

## A note on signatures

The rebase ran with `-c commit.gpgsign=false`, because gpg's pinentry timed out in the
container, so the graft commit and the 40 replayed commits were unsigned.
