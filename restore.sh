#!/bin/bash
set -e

git switch -C main backup/main
git switch -C feature-1 backup/feature-1
git switch -C feature-2 backup/feature-2
git switch -C feature-3 backup/feature-3

echo "Restored to initial state:"
git log --oneline --all --graph
