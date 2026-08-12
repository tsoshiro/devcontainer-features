#!/bin/bash
set -e
source dev-container-features-test-lib

check "iptables が入っている" bash -c "command -v iptables"
check "ipset が入っている" bash -c "command -v ipset"
check "init-firewall.sh が配置されている" bash -c "test -x /usr/local/bin/init-firewall.sh"
check "allowlist が生成されている" bash -c "grep -q api.anthropic.com /etc/claude-egress-firewall/domains"
check "OAuth 用ドメインが入っている" bash -c "grep -q platform.claude.com /etc/claude-egress-firewall/domains"
# sudoers ファイルの中身は 0440 root:root なので、このテスト (remoteUser で走る) からは
# 読めない。付与された権限そのものを sudo に問い合わせて確認する。
check "sudoers ファイルが置かれている" bash -c "test -f /etc/sudoers.d/$(id -un)-firewall"
check "init-firewall.sh をパスワード無しで sudo できる" bash -c "sudo -n -l /usr/local/bin/init-firewall.sh"

reportResults
