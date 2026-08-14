#!/usr/bin/env bash
# Feature の install.sh は root で、イメージビルド中に走る。
#
# マウント先を $HOME 配下ではなく固定パスにしているのは、Feature メタデータの
# mounts / containerEnv が静的で、_REMOTE_USER やそのホームを展開できないため。
# ユーザー名に依存しないパスにしておけば node / vscode / root のどれでも動く。
set -euo pipefail

USERNAME="${_REMOTE_USER:-root}"
USER_HOME="${_REMOTE_USER_HOME:-/root}"
CONFIG_DIR=/var/lib/claude-config

echo "[claude-config-volume] setting up ${CONFIG_DIR} for user=${USERNAME}"

# named volume は初回マウント時にイメージ側の同パスの内容と所有者を引き継ぐ。
# ここで作って chown しておかないと root 所有の volume ができ、remoteUser が書けない。
mkdir -p "$CONFIG_DIR"
chown "${USERNAME}:$(id -gn "$USERNAME")" "$CONFIG_DIR"
chmod 0700 "$CONFIG_DIR"

# CLAUDE_CONFIG_DIR を見ないコード (~/.claude 決め打ち) も volume 側に着地させる。
if [ -e "${USER_HOME}/.claude" ] && [ ! -L "${USER_HOME}/.claude" ]; then
  cp -a "${USER_HOME}/.claude/." "${CONFIG_DIR}/" 2>/dev/null || true
  rm -rf "${USER_HOME}/.claude"
fi
ln -sfn "$CONFIG_DIR" "${USER_HOME}/.claude"
chown -h "${USERNAME}:$(id -gn "$USERNAME")" "${USER_HOME}/.claude"

echo "[claude-config-volume] ${USER_HOME}/.claude -> ${CONFIG_DIR}"
echo "[claude-config-volume] done"
