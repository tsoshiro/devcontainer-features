#!/bin/bash
set -e
source dev-container-features-test-lib

# このテストは remoteUser で走る。
# mounts は features test のハーネスでも適用されることを実測で確認済み
# (docker run に --mount type=volume,src=claude-code-config-<devcontainerId> が出る)。
# containerEnv は docker run に -e が付かないため、ここでは検証しない。
check "config dir がある" bash -c 'test -d "$HOME/.claude"'
check "remoteUser が所有している" bash -c 'test -O "$HOME/.claude"'
check "remoteUser として書き込める" \
  bash -c 'touch "$HOME/.claude/.write-test" && rm "$HOME/.claude/.write-test"'
check "他ユーザーから見えない (700)" \
  bash -c '[ "$(stat -c %a "$HOME/.claude")" = "700" ]'

reportResults
