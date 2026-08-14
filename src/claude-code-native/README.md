# Claude Code (native installer)

公式ネイティブインストーラー（`https://claude.ai/install.sh`）で Claude Code CLI を入れる。npm に依存しないので、egress を絞ったコンテナで npm レジストリを allowlist に足さずに済む。インストール後は Claude Code 自身が `downloads.claude.ai` から自動更新するため、コンテナの再ビルドは要らない。

## オプション

| Id | 型 | 既定値 | 説明 |
| --- | --- | --- | --- |
| `configDir` | string | `""` | `CLAUDE_CONFIG_DIR` に設定するパス。空なら設定しない。**自分で `mounts` を書く場合だけ使う** |

volume の用意ごと任せたいなら [`claude-config-volume`](../claude-config-volume) を併用し、`configDir` は空のままにする。両方を指定すると競合する（`configDir` は `/etc/profile.d` で export するので、ログインシェルでは `containerEnv` を上書きしてしまう）。

## 補足

- インストールは `_REMOTE_USER` として実行される（root で入れると `/root` 配下になり remoteUser から見えないため）
- `~/.local/bin/claude` はバージョン付きバイナリへの symlink で、自動更新時に張り替えられる。`/usr/local/bin/claude` からさらに symlink を張ってあるので、PATH やシェルの種類に関係なく引ける
- `CLAUDE_CONFIG_DIR` を設定しないと `~/.claude.json`（OAuth アカウント / MCP 設定 / プロジェクト信頼記録）が volume の外に残り、コンテナ再作成のたびにサインインが失われる
