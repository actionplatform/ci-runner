#!/bin/bash
set -euo pipefail
shopt -s nullglob

files=(*.js scenarios/*.js)
test "${#files[@]}" -gt 0

for file in "${files[@]}"; do
  k6 inspect "$file"
done
