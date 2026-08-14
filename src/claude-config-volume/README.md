# Claude Code config volume

Claude Code の設定を devcontainer ごとの named volume に永続化する。取り込む側は `mounts` も `CLAUDE_CONFIG_DIR` も書かなくてよい。

```json
"features": {
  "ghcr.io/tsoshiro/devcontainer-features/claude-code-native:1": {},
  "ghcr.io/tsoshiro/devcontainer-features/claude-config-volume:1": {}
}
```

オプションは無い。

## 何をするか

| | |
| --- | --- |
| mount | `claude-code-config-${devcontainerId}` → `/var/lib/claude-config` |
| `containerEnv` | `CLAUDE_CONFIG_DIR=/var/lib/claude-config` |
| install.sh | ディレクトリを作って `_REMOTE_USER` に chown、`~/.claude` をそこへの symlink にする |

## なぜ `$HOME/.claude` ではなく固定パスか

Feature メタデータの `mounts` / `containerEnv` は**静的**で、オプションの値も `_REMOTE_USER` も展開できない（`${devcontainerId}` だけは `mounts` で使える）。`/home/vscode/.claude` と書くと `remoteUser` が `node` の環境で壊れるため、ユーザー名に依存しないパスにしてある。

`~/.claude` からは symlink を張るので、`CLAUDE_CONFIG_DIR` を見ずに `~/.claude` を決め打ちするコードも同じ volume に着地する。

## `claude-code-native` との順序

**指定しない。** どちらが先でも成立する — native が先なら install.sh が既存の `~/.claude` の中身を volume 側にコピーしてから symlink に差し替え、この Feature が先なら installer が symlink 越しに volume へ書く。

`installsAfter` は使わないこと。名前に反して soft dependency ではなく、CLI が参照先を registry から解決しようとして、失敗すると throw する（`containerFeaturesOrder.ts`）。publish 前は必ず落ちる。

## なぜ volume を repo ごとに分けるか

`${devcontainerId}` は workspace ごとに異なるので、volume も自動的に分かれる。1 つの volume を全 repo で共有すると、**ある repo の悪意あるコードから他 repo の資格情報・信頼記録まで読める**。

## `claude-code-native` の `configDir` との併用

**併用しないこと。** `configDir` は `/etc/profile.d` に `export CLAUDE_CONFIG_DIR` を書くので、ログインシェルではこの Feature の `containerEnv` を上書きしてしまう。

- volume の管理を任せる → この Feature を使い、`configDir` は空のまま
- 自分で `mounts` を書く → この Feature を使わず、`configDir` にそのパスを指定する

## 既存環境から移行する場合

適用後の初回起動で **1 回だけ再ログインが発生する**。volume 側に `.claude.json` がまだ無いため。避けたい場合は適用前にコピーしておく。

```bash
cp ~/.claude.json ~/.claude/.claude.json
```
