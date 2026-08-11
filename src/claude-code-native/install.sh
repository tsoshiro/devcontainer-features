#!/usr/bin/env bash
# Feature の install.sh は root で、イメージビルド中に走る。
set -euo pipefail

CONFIG_DIR="${CONFIGDIR:-}"
USERNAME="${_REMOTE_USER:-root}"
USER_HOME="${_REMOTE_USER_HOME:-/root}"

echo "[claude-code-native] installing for user=${USERNAME} home=${USER_HOME}"

# curl と ca-certificates はインストーラの取得に要る
if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y --no-install-recommends ca-certificates curl
  rm -rf /var/lib/apt/lists/*
elif command -v apk >/dev/null 2>&1; then
  apk add --no-cache ca-certificates curl bash
else
  echo "[claude-code-native] ERROR: apt-get / apk のどちらも見つからない" >&2
  exit 1
fi

# インストーラは対象ユーザーとして実行する。root で実行すると /root 配下に入り、
# remoteUser から見えない。
if [ "$USERNAME" = "root" ]; then
  curl -fsSL https://claude.ai/install.sh | bash
else
  su - "$USERNAME" -c 'curl -fsSL https://claude.ai/install.sh | bash'
fi

# ~/.local/bin/claude はバージョン付きバイナリへの symlink で、自動更新時に
# 張り替えられる。/usr/local/bin から symlink を張っておけば、PATH やログイン
# シェルの種類に関係なく `claude` が引ける (更新後も追随する)。
if [ -e "${USER_HOME}/.local/bin/claude" ]; then
  ln -sf "${USER_HOME}/.local/bin/claude" /usr/local/bin/claude
  echo "[claude-code-native] linked /usr/local/bin/claude -> ${USER_HOME}/.local/bin/claude"
else
  echo "[claude-code-native] ERROR: ${USER_HOME}/.local/bin/claude が見つからない" >&2
  exit 1
fi

# 非ログインシェルでも PATH が通るように
cat > /etc/profile.d/claude-code.sh <<PROFILE
export PATH="\$HOME/.local/bin:\$PATH"
PROFILE
chmod 0644 /etc/profile.d/claude-code.sh

if [ -n "$CONFIG_DIR" ]; then
  # containerEnv は Feature から確実に指定できないため、profile 経由で設定する。
  # devcontainer.json 側で containerEnv に書ける場合はそちらが確実。
  cat >> /etc/profile.d/claude-code.sh <<PROFILE
export CLAUDE_CONFIG_DIR="${CONFIG_DIR}"
PROFILE
  echo "[claude-code-native] CLAUDE_CONFIG_DIR=${CONFIG_DIR}"
fi

echo "[claude-code-native] done"
