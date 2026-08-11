#!/bin/bash
set -e
source dev-container-features-test-lib

check "iptables が入っている" bash -c "command -v iptables"
check "ipset が入っている" bash -c "command -v ipset"
check "init-firewall.sh が配置されている" bash -c "test -x /usr/local/bin/init-firewall.sh"
check "allowlist が生成されている" bash -c "grep -q api.anthropic.com /etc/claude-egress-firewall/domains"
check "OAuth 用ドメインが入っている" bash -c "grep -q platform.claude.com /etc/claude-egress-firewall/domains"
check "sudoers が init-firewall.sh のみを許可している" bash -c "grep -q 'NOPASSWD: /usr/local/bin/init-firewall.sh' /etc/sudoers.d/*-firewall"

reportResults
