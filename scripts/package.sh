#!/bin/bash
set -euo pipefail

cd "$1"
pipx install poetry
poetry version "${VERSION#v}"
poetry build
pipx run twine check --strict dist/*
