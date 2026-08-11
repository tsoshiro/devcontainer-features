# Claude Code egress firewall

外向き通信を許可ドメインだけに絞る。`NET_ADMIN` / `NET_RAW` は Feature が `capAdd` で付与し、`postStartCommand` で初期化される。

## オプション

| Id | 型 | 既定値 | 説明 |
| --- | --- | --- | --- |
| `extraDomains` | string | `""` | 追加で許可するドメイン。カンマ区切り（例: `registry.npmjs.org,pypi.org`） |
| `includeGithub` | boolean | `true` | GitHub 関連ドメインを許可する。`gh` でコンテナ内から PR を作る場合は必要 |

既定の allowlist は `api.anthropic.com` / `sentry.io` / `platform.claude.com` / `claude.ai` / `claude.com` / `downloads.claude.ai`。生成結果は `/etc/claude-egress-firewall/domains` にある。

`platform.claude.com` を外すと OAuth トークンの refresh が失敗し、コンテナ再起動の度に再ログインを求められる。

## 設計

- **DNS はコンテナの resolver 宛だけ許可する**。宛先を無制限に開けると任意の DNS サーバに到達でき、allowlist を迂回する経路（DNS トンネリング等）が残る
- **許可外は REJECT で即座に落とす**。DROP だとタイムアウトまでハングして原因が分かりにくい。REJECT ターゲットが無いカーネルでは policy DROP にフォールバックする
- **起動時に両方向を実測して検証する**。遮断側（`example.com`）と許可側（allowlist の先頭ドメイン）を curl し、想定と違えば非 0 で終了する
- **名前解決の失敗は警告に留める**。ドメインが 1 つ廃止されただけでコンテナに入れなくなるのを避けるため。allowlist が機能しているかは上の実測で判定する

## トラブルシュート

| 症状 | 対処 |
| --- | --- |
| 検証に失敗してコンテナに入れない | 一時的な DNS 障害が多いのでまず再試行。駄目なら `SKIP_FIREWALL=1` を `containerEnv` か `docker run -e` で渡して起動し、調査する |
| 途中まで動いていたのに通信が落ちた | 許可 IP は起動時の 1 回だけ解決している。CDN の IP ローテーションが原因なので `sudo /usr/local/bin/init-firewall.sh` を再実行する |
| `WARN: 名前解決できなかったドメイン` | 起動は続行される。NXDOMAIN なら廃止されたドメインなので allowlist から外してよい |
