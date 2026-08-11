#!/bin/bash
set -e
source dev-container-features-test-lib

check "claude が PATH から引ける" bash -c "command -v claude"
check "/usr/local/bin/claude の symlink がある" bash -c "test -L /usr/local/bin/claude"
check "バージョンが取れる" bash -c "claude --version"
check "npm でインストールされていない" bash -c "! (command -v npm >/dev/null 2>&1 && npm ls -g @anthropic-ai/claude-code >/dev/null 2>&1)"

reportResults
