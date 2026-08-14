#!/usr/bin/env bash
# Feature の install.sh は root で、イメージビルド中に走る。
#
# マウント先を直書きしているのは、Feature メタデータの mounts / containerEnv が
# 静的で _REMOTE_USER_HOME を展開できないため。
#
# そのうえで $HOME の外 (/var/lib/... 等) には置けない。devcontainer CLI は
# ホストと UID が食い違うとき remoteUser の UID を張り替えるが、その chown は
# ホームフォルダにしか及ばないため (scripts/updateUID.Dockerfile の
# `chown -R $NEW_UID:$NEW_GID $HOME_FOLDER`)、ホーム外に置いた volume は
# 古い UID 所有のまま残り remoteUser が書けなくなる。
set -euo pipefail

USERNAME="${_REMOTE_USER:-root}"
USER_HOME="${_REMOTE_USER_HOME:-/root}"
CONFIG_DIR=/home/vscode/.claude

if [ "$USER_HOME" != "/home/vscode" ]; then
  cat >&2 <<MSG
[claude-config-volume] ERROR: この Feature は remoteUser が vscode のイメージ専用です。
  検出: user=${USERNAME} home=${USER_HOME}

  volume を自分で管理し、claude-code-native の configDir オプションに
  そのパスを指定してください:

    "features": {
      "ghcr.io/tsoshiro/devcontainer-features/claude-code-native:1": {
        "configDir": "${USER_HOME}/.claude"
      }
    },
    "mounts": [
      "source=claude-code-config-\${devcontainerId},target=${USER_HOME}/.claude,type=volume"
    ]
MSG
  exit 1
fi

echo "[claude-config-volume] setting up ${CONFIG_DIR} for user=${USERNAME}"

# named volume は初回マウント時にイメージ側の同パスの内容と所有者を引き継ぐ。
# ここで作っておかないと root 所有の空 volume ができ、remoteUser が書けない。
mkdir -p "$CONFIG_DIR"
chown "${USERNAME}:$(id -gn "$USERNAME")" "$CONFIG_DIR"
chmod 0700 "$CONFIG_DIR"

echo "[claude-config-volume] done"
