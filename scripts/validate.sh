#!/usr/bin/env bash

set -uo pipefail

PASSED=0
FAILED=0

if [[ $EUID -ne 0 ]]; then
    echo "Run this script using sudo."
    exit 1
fi

check() {
    local description="$1"
    shift

    if "$@" >/dev/null 2>&1; then
        printf '[PASS] %s\n' "$description"
        ((PASSED+=1))
    else
        printf '[FAIL] %s\n' "$description"
        ((FAILED+=1))
    fi
}

denied() {
    ! "$@" >/dev/null 2>&1
}

mount_option() {
    local options
    options=$(findmnt -n -o OPTIONS --mountpoint /srv/nexinfra) || return 1
    [[ ",$options," == *",$1,"* ]]
}

echo "========================================"
echo " NexInfra Infrastructure Validation"
echo "========================================"
echo

# User and group management

for group in engineering qa finance sysadmins; do
    check "Group exists: $group" getent group "$group"
done

for account in eng01 eng02 qa01 qa02 fin01 fin02 admin01 nexreport; do
    check "Account exists: $account" id "$account"
done

check "Reporting account has no login shell" \
    bash -c '[[ "$(getent passwd nexreport | cut -d: -f7)" == "/usr/sbin/nologin" ]]'

# Storage

check "Dedicated storage mounted" \
    mountpoint -q /srv/nexinfra

check "Storage uses ext4" \
    bash -c '[[ "$(findmnt -n -o FSTYPE --mountpoint /srv/nexinfra)" == "ext4" ]]'

check "Storage nodev protection" mount_option nodev

check "Storage nosuid protection" mount_option nosuid

check "Disk image permissions are 600" \
    bash -c '[[ "$(stat -c %a /var/lib/nexinfra/nexinfra.img)" == "600" ]]'

# Departmental access

check "Engineering access permitted" \
    runuser -u eng01 -- test -w /srv/nexinfra/engineering

check "Finance access to engineering denied" \
    denied runuser -u fin01 -- test -x /srv/nexinfra/engineering

check "Administrator access to engineering" \
    runuser -u admin01 -- test -x /srv/nexinfra/engineering

check "Reporting account can write reports" \
    runuser -u nexreport -- test -w /srv/nexinfra/reports

# Service management

for unit in \
    nexinfra-storage.service \
    nexinfra-firewall.service \
    nexinfra-sshd.service \
    nexinfra-report.timer
do
    check "Unit active: $unit" \
        systemctl is-active --quiet "$unit"

    check "Startup enabled: $unit" \
        systemctl is-enabled --quiet "$unit"
done

# Network security

check "NexInfra SSH port available" \
    nc -z -w 3 127.0.0.1 2222

check "Firewall table exists" \
    nft list table inet nexinfra

# Privilege delegation

check "Sudoers configuration valid" \
    visudo -c

check "Engineering reporting privilege permitted" \
    sudo -l -U eng01 \
    /usr/bin/systemctl restart nexinfra-report.service

check "Engineering Nginx privilege denied" \
    denied sudo -l -U eng01 \
    /usr/bin/systemctl restart nginx.service

# Monitoring

check "Health report exists and contains data" \
    test -s /srv/nexinfra/reports/health.log

check "Log rotation configuration exists" \
    test -f /etc/logrotate.d/nexinfra-report

check "Log rotation timer active" \
    systemctl is-active --quiet logrotate.timer

# Service hardening

check "Reporting filesystem protection enabled" \
    bash -c '[[ "$(systemctl show -p ProtectSystem --value nexinfra-report.service)" == "strict" ]]'

check "Reporting home protection enabled" \
    bash -c '[[ "$(systemctl show -p ProtectHome --value nexinfra-report.service)" == "yes" ]]'

check "Reporting memory limit configured" \
    bash -c '[[ "$(systemctl show -p MemoryMax --value nexinfra-report.service)" == "67108864" ]]'

echo
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Total:  $((PASSED + FAILED))"
echo "========================================"

if (( FAILED > 0 )); then
    exit 1
fi

exit 0#!/usr/bin/env bash

set -uo pipefail

PASSED=0
FAILED=0

if [[ $EUID -ne 0 ]]; then
    echo "Run this script using sudo."
    exit 1
fi

check() {
    local description="$1"
    shift

    if "$@" >/dev/null 2>&1; then
        printf '[PASS] %s\n' "$description"
        ((PASSED+=1))
    else
        printf '[FAIL] %s\n' "$description"
        ((FAILED+=1))
    fi
}

denied() {
    ! "$@" >/dev/null 2>&1
}

mount_option() {
    local options
    options=$(findmnt -n -o OPTIONS --mountpoint /srv/nexinfra) || return 1
    [[ ",$options," == *",$1,"* ]]
}

echo "========================================"
echo " NexInfra Infrastructure Validation"
echo "========================================"
echo

# User and group management

for group in engineering qa finance sysadmins; do
    check "Group exists: $group" getent group "$group"
done

for account in eng01 eng02 qa01 qa02 fin01 fin02 admin01 nexreport; do
    check "Account exists: $account" id "$account"
done

check "Reporting account has no login shell" \
    bash -c '[[ "$(getent passwd nexreport | cut -d: -f7)" == "/usr/sbin/nologin" ]]'

# Storage

check "Dedicated storage mounted" \
    mountpoint -q /srv/nexinfra

check "Storage uses ext4" \
    bash -c '[[ "$(findmnt -n -o FSTYPE --mountpoint /srv/nexinfra)" == "ext4" ]]'

check "Storage nodev protection" mount_option nodev

check "Storage nosuid protection" mount_option nosuid

check "Disk image permissions are 600" \
    bash -c '[[ "$(stat -c %a /var/lib/nexinfra/nexinfra.img)" == "600" ]]'

# Departmental access

check "Engineering access permitted" \
    runuser -u eng01 -- test -w /srv/nexinfra/engineering

check "Finance access to engineering denied" \
    denied runuser -u fin01 -- test -x /srv/nexinfra/engineering

check "Administrator access to engineering" \
    runuser -u admin01 -- test -x /srv/nexinfra/engineering

check "Reporting account can write reports" \
    runuser -u nexreport -- test -w /srv/nexinfra/reports

# Service management

for unit in \
    nexinfra-storage.service \
    nexinfra-firewall.service \
    nexinfra-sshd.service \
    nexinfra-report.timer
do
    check "Unit active: $unit" \
        systemctl is-active --quiet "$unit"

    check "Startup enabled: $unit" \
        systemctl is-enabled --quiet "$unit"
done

# Network security

check "NexInfra SSH port available" \
    nc -z -w 3 127.0.0.1 2222

check "Firewall table exists" \
    nft list table inet nexinfra

# Privilege delegation

check "Sudoers configuration valid" \
    visudo -c

check "Engineering reporting privilege permitted" \
    sudo -l -U eng01 \
    /usr/bin/systemctl restart nexinfra-report.service

check "Engineering Nginx privilege denied" \
    denied sudo -l -U eng01 \
    /usr/bin/systemctl restart nginx.service

# Monitoring

check "Health report exists and contains data" \
    test -s /srv/nexinfra/reports/health.log

check "Log rotation configuration exists" \
    test -f /etc/logrotate.d/nexinfra-report

check "Log rotation timer active" \
    systemctl is-active --quiet logrotate.timer

# Service hardening

check "Reporting filesystem protection enabled" \
    bash -c '[[ "$(systemctl show -p ProtectSystem --value nexinfra-report.service)" == "strict" ]]'

check "Reporting home protection enabled" \
    bash -c '[[ "$(systemctl show -p ProtectHome --value nexinfra-report.service)" == "yes" ]]'

check "Reporting memory limit configured" \
    bash -c '[[ "$(systemctl show -p MemoryMax --value nexinfra-report.service)" == "67108864" ]]'

echo
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Total:  $((PASSED + FAILED))"
echo "========================================"

if (( FAILED > 0 )); then
    exit 1
fi

exit 0
