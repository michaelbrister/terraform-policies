#!/usr/bin/env bash
# GitHub-hosted Ubuntu x64 runners only.
set -euo pipefail
dir=$(mktemp -d "${RUNNER_TEMP:?}/conftest.XXXXXX")
cd "$dir"
curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 \
  https://github.com/open-policy-agent/conftest/releases/download/v0.71.1/conftest_0.71.1_Linux_x86_64.tar.gz -o release.tar.gz
echo 'c3f6b2a753bd56e377a1e51a95ae3e057f926f2e9139f7d5b5dfbbaf810f7985  release.tar.gz' | sha256sum -c -
tar -xzf release.tar.gz conftest
echo "$dir" >> "$GITHUB_PATH"
