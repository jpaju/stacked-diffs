# Working with stacked diffs

This guide is inspired by [Working with stacked branches in Git is easier with --update-refs](https://andrewlock.net/working-with-stacked-branches-in-git-is-easier-with-update-refs/) by Andrew Lock.

Stacked diffs (or stacked PRs) is a workflow where you split a large feature into multiple branches, each building on top of the previous one. Each branch gets its own PR, making code review easier.

```
main
 └── feature-1 (PR #1 → main)
      └── feature-2 (PR #2 → feature-1)
           └── feature-3 (PR #3 → feature-2)
```

This repo is a playground to learn two common scenarios when working with stacked diffs.

## Setup

The repo has the following branch structure:

```
* feat-3: Extend feature3      (feature-3)
* feat-3: Add feature3 file
* feat-2: Extend feature2      (feature-2)
* feat-2: Add feature2 file
* feat-1: Extend feature1      (feature-1)
* feat-1: Add feature1 file
* Add base config              (main)
* Initial commit
```

## How to follow along

This repo is meant to be a playground - try the commands yourself as you read through.

To check the current branch structure at any point:

```bash
git log --oneline --all --graph
```

If something goes wrong or you want to start over, run:

```bash
./restore.sh
```

This script resets all branches (`main`, `feature-1`, `feature-2`, `feature-3`) to their original commits.

## Problem 1: Rebasing the stack when main updates

A new commit is added to `main`. Now all your feature branches are behind.

To simulate this, add a commit to `main`:

```bash
git switch main
echo "New feature" >> config.txt
git add config.txt
git commit -m "New commit"
```

**Current state:**

```
* New commit                   (main)
| * feat-3: Extend feature3    (feature-3)
| * feat-3: Add feature3 file
| * feat-2: Extend feature2    (feature-2)
| * feat-2: Add feature2 file
| * feat-1: Extend feature1    (feature-1)
| * feat-1: Add feature1 file
|/
* Add base config
* Initial commit
```

### The tedious way

Normally, you'd need to rebase each branch separately:

```bash
git switch feature-1
git rebase main

git switch feature-2
git rebase feature-1

git switch feature-3
git rebase feature-2
```

This is tedious and error-prone, especially with many branches.

### The easy way

To make this easier, git has an option called [`--update-refs`](https://git-scm.com/docs/git-rebase#Documentation/git-rebase.txt---update-refs). When rebasing, it automatically updates any intermediate branches that point to commits being rebased. This means you only need to rebase the topmost branch and git handles the rest.

```bash
git switch feature-3
git rebase main --update-refs
```

**After:**

```
* feat-3: Extend feature3      (feature-3)
* feat-3: Add feature3 file
* feat-2: Extend feature2      (feature-2)
* feat-2: Add feature2 file
* feat-1: Extend feature1      (feature-1)
* feat-1: Add feature1 file
* New commit                   (main)
* Add base config
* Initial commit
```

All three feature branches are now rebased on top of the updated `main`.

You can also enable `--update-refs` by default:

```bash
git config --global rebase.updateRefs true
```

## Problem 2: Squash-merge breaks the stack

When `feature-1` PR is merged to `main` using **squash merge**, the two original commits are replaced by a single squashed commit. Now `feature-2` and `feature-3` still contain the original commits, which will cause conflicts when rebasing.

To simulate this, first restore to initial state, then squash-merge `feature-1` into `main`:

```bash
./restore.sh
git switch main
git merge --squash feature-1
git commit -m "feat-1: Add feature1 (squashed)"
```

**After squash-merge of feature-1:**

```
* feat-1: Add feature1 (squashed)   (main)
| * feat-3: Extend feature3         (feature-3)
| * feat-3: Add feature3 file
| * feat-2: Extend feature2         (feature-2)
| * feat-2: Add feature2 file
| * feat-1: Extend feature1         <- these commits are now "orphaned"
| * feat-1: Add feature1 file       <-
|/
* Add base config
* Initial commit
```

**Solution:** Use `git rebase --onto` to skip the commits that were squashed.

```bash
git switch feature-3
git rebase --onto main feature-1 --update-refs
```

The `--onto` flag gives you control over which commits to replay:

- `main` = the new base (where to put the commits)
- `feature-1` = the old base (start taking commits _after_ this point)

This tells git: "take all commits after `feature-1` and replay them onto `main`", effectively skipping the `feature-1` commits that are now squashed.

**After:**

```
* feat-3: Extend feature3           (feature-3)
* feat-3: Add feature3 file
* feat-2: Extend feature2           (feature-2)
* feat-2: Add feature2 file
* feat-1: Add feature1 (squashed)   (main)
* Add base config
* Initial commit
```

Now `feature-2` and `feature-3` are cleanly stacked on top of the squashed `main`.
