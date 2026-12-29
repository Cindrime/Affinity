#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")"
src=${1:?Specificare la cartella privata R8}
python3 check.py "$src"
test ! -e ios/R8.bundle
mkdir ios/R8.bundle
for file in d.r8 e.r8 tokens.db; do cp "$src/$file" ios/R8.bundle/; done
python3 check.py ios/R8.bundle
