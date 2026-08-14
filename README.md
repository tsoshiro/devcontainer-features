# devcontainer-features

Claude Code を隔離されたコンテナで動かすための [Dev Container Features](https://containers.dev/implementors/features/)。

| Feature | 内容 |
| --- | --- |
| [`claude-code-native`](./src/claude-code-native) | 公式ネイティブインストーラーで Claude Code CLI を入れる（npm 非依存） |
| [`claude-egress-firewall`](./src/claude-egress-firewall) | 外向き通信を許可ドメインだけに絞り、効いていることを起動時に実測する |
| [`claude-config-volume`](./src/claude-config-volume) | 設定とサインインを devcontainer ごとの named volume に永続化する（`remoteUser` が `vscode` のイメージ専用） |

## 使い方

volume の管理ごと任せる場合。これだけでサインインが保持され、volume は repo ごとに分かれる。

```json
{
  "image": "mcr.microsoft.com/devcontainers/base:debian",
  "features": {
    "ghcr.io/tsoshiro/devcontainer-features/claude-code-native:1": {},
    "ghcr.io/tsoshiro/devcontainer-features/claude-config-volume:1": {},
    "ghcr.io/tsoshiro/devcontainer-features/claude-egress-firewall:1": {}
  },
  "remoteUser": "vscode"
}
```

`remoteUser` が `vscode` 以外（`node` など）の場合、`claude-config-volume` はビルド時に明示的にエラーになる。マウント先を直書きしており、ホーム配下でないと UID 張り替えに追随できないため（[理由](./src/claude-config-volume#なぜホーム配下でなければならないか)）。

その場合は `claude-config-volume` を使わず、`configDir` にマウント先を指定する。

```json
{
  "features": {
    "ghcr.io/tsoshiro/devcontainer-features/claude-code-native:1": {
      "configDir": "/home/node/.claude"
    }
  },
  "mounts": [
    "source=claude-code-config-${devcontainerId},target=/home/node/.claude,type=volume"
  ],
  "remoteUser": "node"
}
```

**両方は併用しない。** `configDir` は `/etc/profile.d` で export するため、ログインシェルで `claude-config-volume` の `containerEnv` を上書きしてしまう。

### なぜ公式 Feature ではなくこれか

Anthropic の [`claude-code` Feature](https://github.com/anthropics/devcontainer-features) は `npm install -g @anthropic-ai/claude-code` でインストールする。egress を絞る構成では、自動更新のために npm レジストリを allowlist に追加することになり、**ユーザー投稿コンテンツを配る巨大なドメインを開ける**ことになる。

ネイティブインストーラーなら配信元は `downloads.claude.ai` だけで済む。npm を使う構成なら公式 Feature のほうが手間がない。

## 設計の要点

### ログイン状態の永続化には `CLAUDE_CONFIG_DIR` が要る

`~/.claude` に volume をマウントするだけでは**サインインが保持されない**。トークンは `~/.claude/.credentials.json` にあるが、**アカウントの紐付け `oauthAccount` は `~/.claude.json`** にあり、これは `~/.claude` の *外* にあるため。

`CLAUDE_CONFIG_DIR` を volume と同じパスに向けると `.claude.json` も volume に入る。

既存環境に後から適用すると **1 回だけ再ログインが発生する**（初回起動時、volume 側に `.claude.json` がまだ無いため）。避けたい場合は適用前にコピーしておく:

```bash
cp ~/.claude.json ~/.claude/.claude.json
```

### volume は repo ごとに分ける

1 つの volume を全 repo で共有すると、ある repo の悪意あるコードから他 repo の資格情報・信頼記録まで読める。`${devcontainerId}` を volume 名に入れると、同じ設定を使い回しながら分離を保てる。

### firewall は fail closed

検証に失敗すると `postStartCommand` が非 0 で終わる。コンテナに入れなくなった場合は `SKIP_FIREWALL=1` を `containerEnv` か `docker run -e` で渡すと初期化をスキップできる。

## 開発

```bash
npm install -g @devcontainers/cli
devcontainer features test --features claude-code-native --base-image mcr.microsoft.com/devcontainers/base:debian .
```

publish は `Release dev container features` ワークフローを手動実行する（GHCR へ push）。`src/*/devcontainer-feature.json` の `version` を上げてから実行すること。
