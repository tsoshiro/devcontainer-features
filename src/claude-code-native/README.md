
# Claude Code (native installer) (claude-code-native)

公式ネイティブインストーラーで Claude Code CLI を入れる。npm に依存しないので、egress を絞ったコンテナで npm レジストリを allowlist に足さずに済む。以降は Claude Code 自身が downloads.claude.ai から自動更新する。

## Example Usage

```json
"features": {
    "ghcr.io/tsoshiro/devcontainer-features/claude-code-native:1": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| configDir | CLAUDE_CONFIG_DIR に設定するパス。~/.claude に named volume をマウントしている場合は同じパスを指定する。空なら設定しない。設定しないと ~/.claude.json (OAuth アカウント / MCP 設定 / プロジェクト信頼記録) が volume の外に残り、コンテナ再作成のたびにサインインが失われる。 | string | - |

## Customizations

### VS Code Extensions

- `anthropic.claude-code`

## 設定の永続化をどちらで行うか

volume の用意ごと任せるなら [`claude-config-volume`](../claude-config-volume) を併用し、`configDir` は空のままにする。自分で `mounts` を書くなら `configDir` にそのパスを指定する。

**両方を指定しないこと。** `configDir` は `/etc/profile.d` で export するので、ログインシェルでは `claude-config-volume` の `containerEnv` を上書きしてしまう。

`CLAUDE_CONFIG_DIR` を設定しないと `~/.claude.json`（OAuth アカウント / MCP 設定 / プロジェクト信頼記録）が volume の外に残り、コンテナ再作成のたびにサインインが失われる。トークン自体は `~/.claude/.credentials.json` にあるが、アカウントの紐付けは `~/.claude.json` 側にあるため、`~/.claude` に volume をマウントするだけでは足りない。

## 補足

- インストールは `_REMOTE_USER` として実行される（root で入れると `/root` 配下になり remoteUser から見えないため）
- `~/.local/bin/claude` はバージョン付きバイナリへの symlink で、自動更新時に張り替えられる。`/usr/local/bin/claude` からさらに symlink を張ってあるので、PATH やシェルの種類に関係なく引ける
- 自動更新の配信元は `downloads.claude.ai` だけ。npm を使う構成と違い、レジストリ全体を allowlist に開ける必要がない

---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/tsoshiro/devcontainer-features/blob/main/src/claude-code-native/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
