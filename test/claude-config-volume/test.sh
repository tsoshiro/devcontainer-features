#!/bin/bash
set -e
source dev-container-features-test-lib

# このテストは remoteUser で走る。
# mounts / containerEnv が実際に適用されるかは devcontainer features test の
# ハーネス次第なので、ここでは install.sh が作る状態だけを検証する。
# volume が本当にマウントされ CLAUDE_CONFIG_DIR が入るかは、実際に
# devcontainer up したコンテナで確認すること。
check "config dir がある" bash -c "test -d /var/lib/claude-config"
check "remoteUser が所有している" bash -c "test -O /var/lib/claude-config"
check "~/.claude が config dir への symlink" \
  bash -c 'test -L "$HOME/.claude" && test "$(readlink -f "$HOME/.claude")" = /var/lib/claude-config'
check "remoteUser として書き込める" \
  bash -c 'touch "$HOME/.claude/.write-test" && rm "$HOME/.claude/.write-test"'

reportResults
