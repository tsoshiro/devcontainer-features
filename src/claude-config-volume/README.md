
# Claude Code config volume (claude-config-volume)

Claude Code の設定 (認証情報 / MCP 設定 / プロジェクト信頼記録) を devcontainer ごとの named volume に永続化する。volume 名に ${devcontainerId} を含めるので repo ごとに分離される。取り込む側は mounts も CLAUDE_CONFIG_DIR も書かなくてよい。remoteUser が vscode のイメージ専用。それ以外では claude-code-native の configDir オプションを使う。

## Example Usage

```json
"features": {
    "ghcr.io/tsoshiro/devcontainer-features/claude-config-volume:1": {}
}
```

## 前提: `remoteUser` が `vscode` であること

マウント先を `/home/vscode/.claude` に直書きしている。**それ以外のユーザーではビルド時に明示的にエラーになる**（`node` など）。その場合は [`claude-code-native`](../claude-code-native) の `configDir` オプションと自前の `mounts` を使う。

## 何をするか

| | |
| --- | --- |
| mount | `claude-code-config-${devcontainerId}` → `/home/vscode/.claude` |
| `containerEnv` | `CLAUDE_CONFIG_DIR=/home/vscode/.claude` |
| install.sh | ディレクトリを 0700 で作り `_REMOTE_USER` に chown する |

## なぜホーム配下でなければならないか

Feature メタデータの `mounts` / `containerEnv` は**静的**で、オプションの値も `_REMOTE_USER_HOME` も展開できない（`${devcontainerId}` だけは `mounts` で使える）。そのためパスの直書きは避けられない。

そのうえで **`/var/lib/...` のようなホーム外に置くと壊れる**。devcontainer CLI はホストとユーザー UID が食い違うとき remoteUser の UID を張り替えるが、その chown はホームフォルダにしか及ばない。

```dockerfile
# devcontainers/cli scripts/updateUID.Dockerfile
chown -R $NEW_UID:$NEW_GID $HOME_FOLDER;
```

ホーム外に置いた volume は古い UID 所有のまま残り、remoteUser が書けなくなる。ホーム配下なら、named volume が初回マウント時に**最終イメージの**内容と所有者を引き継ぐので、UID 張り替えの結果が自動的に反映される。

## `claude-code-native` との順序

**指定しない。** どちらが先でも成立する。

`installsAfter` は使わないこと。名前に反して soft dependency ではなく、CLI が参照先を registry から解決しようとして、失敗すると throw する（`containerFeaturesOrder.ts`）。publish 前は必ず落ちる。

## なぜ volume を repo ごとに分けるか

`${devcontainerId}` は workspace ごとに異なるので、volume も自動的に分かれる。1 つの volume を全 repo で共有すると、**ある repo の悪意あるコードから他 repo の資格情報・信頼記録まで読める**。

## `claude-code-native` の `configDir` との併用

**併用しないこと。** `configDir` は `/etc/profile.d` に `export CLAUDE_CONFIG_DIR` を書くので、ログインシェルではこの Feature の `containerEnv` を上書きしてしまう。

## 既存環境から移行する場合

適用後の初回起動で **1 回だけ再ログインが発生する**。volume 側に `.claude.json` がまだ無いため。避けたい場合は適用前にコピーしておく。

```bash
cp ~/.claude.json ~/.claude/.claude.json
```

---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/tsoshiro/devcontainer-features/blob/main/src/claude-config-volume/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
