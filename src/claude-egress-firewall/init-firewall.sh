#!/usr/bin/env bash
# 外向き通信を許可ドメインのみに制限する。
# 実行には CAP_NET_ADMIN / CAP_NET_RAW が必要 (Feature が capAdd で付与する)。
set -euo pipefail

CONF_DIR=/etc/claude-egress-firewall

echo "[init-firewall] resetting iptables / ipset"
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X
iptables -t mangle -F
iptables -t mangle -X
ipset destroy allowed-domains 2>/dev/null || true

# デフォルト deny
iptables -P INPUT DROP
iptables -P OUTPUT DROP
iptables -P FORWARD DROP

# loopback と確立済みコネクションは許可
iptables -A INPUT  -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A INPUT  -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# DNS（許可ドメイン解決のため）。宛先を無制限に開けると、許可ドメイン以外へ
# 到達できる経路が残り (DNS トンネリング等) allowlist の前提が崩れるので、
# コンテナに設定された resolver 宛だけに絞る。
NAMESERVERS=()
while IFS= read -r ns; do
  [ -n "$ns" ] && NAMESERVERS+=("$ns")
done < <(awk '/^nameserver/ { print $2 }' /etc/resolv.conf 2>/dev/null || true)

if [ ${#NAMESERVERS[@]} -eq 0 ]; then
  # /etc/resolv.conf が壊れている場合。DNS を全面禁止にすると何も解決できず
  # 起動不能になるので、警告のうえ従来どおり開ける。
  echo "[init-firewall] WARN: /etc/resolv.conf に nameserver が無い。DNS を宛先無制限で許可する" >&2
  iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
  iptables -A OUTPUT -p tcp --dport 53 -j ACCEPT
else
  for ns in "${NAMESERVERS[@]}"; do
    iptables -A OUTPUT -p udp --dport 53 -d "$ns" -j ACCEPT
    iptables -A OUTPUT -p tcp --dport 53 -d "$ns" -j ACCEPT
  done
fi

ipset create allowed-domains hash:net family inet hashsize 1024 maxelem 65536

# 許可ドメイン一覧。Feature の install.sh が生成する。
DOMAINS=()
while IFS= read -r d; do
  [ -n "$d" ] && DOMAINS+=("$d")
done < <(grep -v '^[[:space:]]*\(#\|$\)' "${CONF_DIR}/domains" 2>/dev/null || true)

if [ ${#DOMAINS[@]} -eq 0 ]; then
  echo "[init-firewall] FAIL: ${CONF_DIR}/domains が空か存在しない" >&2
  exit 1
fi

unresolved=()
for domain in "${DOMAINS[@]}"; do
  ips=""
  # DNS の一時失敗で ipset が歯抜けになると、後段の検証で落ちるか
  # 実行中に許可済みドメインへ繋がらなくなる。数回リトライする。
  for attempt in 1 2 3; do
    ips=$(getent ahosts "$domain" | awk '{ print $1 }' | sort -u || true)
    [ -n "$ips" ] && break
    sleep 1
  done
  if [ -z "$ips" ]; then
    echo "[init-firewall] WARN: failed to resolve $domain" >&2
    unresolved+=("$domain")
    continue
  fi
  while IFS= read -r ip; do
    ipset add allowed-domains "$ip" 2>/dev/null || true
  done <<< "$ips"
done

iptables -A OUTPUT -m set --match-set allowed-domains dst -j ACCEPT

# 許可外は DROP ではなく REJECT で即座に落とす。DROP のままだと接続が
# タイムアウトまでハングして「遅い」としか見えず、原因が firewall だと分かりにくい。
# REJECT ターゲットが無いカーネルでも動くよう、失敗は無視する (policy DROP が残る)。
iptables -A OUTPUT -p tcp -j REJECT --reject-with tcp-reset 2>/dev/null \
  || echo "[init-firewall] WARN: REJECT が使えないため許可外通信は DROP (ハング) になる" >&2
iptables -A OUTPUT -j REJECT --reject-with icmp-port-unreachable 2>/dev/null || true

# --- 設定が実際に効いているかの検証。
# ルールを書いただけで満足すると、壊れていても気付けない (例: ipset に 1 件も
# 入らなかった場合、全部落ちるのに "done" とだけ出る)。両方向を実測する。
verify_failed=0

if curl -sS --max-time 5 -o /dev/null https://example.com 2>/dev/null; then
  echo "[init-firewall] FAIL: 許可していない example.com に到達できてしまった" >&2
  verify_failed=1
else
  echo "[init-firewall] OK: 許可外ドメインは遮断されている (example.com)"
fi

# 許可側の到達確認は allowlist の先頭ドメインで行う
probe="${DOMAINS[0]}"
if curl -sS --max-time 10 -o /dev/null "https://${probe}" 2>/dev/null; then
  echo "[init-firewall] OK: 許可ドメインに到達できる (${probe})"
else
  echo "[init-firewall] FAIL: 許可済みの ${probe} に到達できない" >&2
  verify_failed=1
fi

# 名前解決できないドメインは警告に留める。ここで exit すると、許可リスト中の
# ドメインが 1 つ廃止されただけでコンテナに入れなくなる。
# allowlist が本当に機能しているかは上の 2 つの実測で見る。
if [ ${#unresolved[@]} -gt 0 ]; then
  echo "[init-firewall] WARN: 名前解決できなかったドメイン: ${unresolved[*]}" >&2
  echo "[init-firewall]       廃止されたドメインなら allowlist から削除してよい" >&2
fi

if [ "$verify_failed" -ne 0 ]; then
  cat >&2 <<'MSG'
[init-firewall] 検証に失敗した。ネットワーク制限が意図どおりでない状態なので中断する。
  - 一時的な DNS 障害が原因のことが多い。まずはもう一度実行する。
  - firewall 無しで起動したい場合は SKIP_FIREWALL=1 を渡す (containerEnv / -e)。
  - 途中まで動いていたのに落ちるようになった場合は CDN の IP ローテーション。
    再実行すると解決し直される: sudo /usr/local/bin/init-firewall.sh
MSG
  exit 1
fi

echo "[init-firewall] done. allowed domains:"
printf '  - %s\n' "${DOMAINS[@]}"
