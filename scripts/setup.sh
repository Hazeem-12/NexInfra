#!/usr/bin/env bash
# NexInfra fresh-host installer. Never run against an existing installation.
set -Eeuo pipefail

usage() {
    echo "Usage: $0 --check|--apply /path/to/eng01-ed25519.pub"
    echo "Run as root on a disposable, fresh Ubuntu 24.04 system with systemd."
    echo "--check performs preflight checks only; --apply provisions the lab."
}

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$*"; }

if [[ $# -eq 1 && $1 == --help ]]; then usage; exit 0; fi
[[ $# -eq 2 ]] || { usage; exit 2; }
mode=$1
[[ $mode == --check || $mode == --apply ]] || { usage; exit 2; }
[[ $EUID -eq 0 ]] || die "Run with sudo."
key=$2
repo=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
config="$repo/configs"
image=/var/lib/nexinfra/nexinfra.img
mountdir=/srv/nexinfra

units=(
    nexinfra-storage.service
    nexinfra-firewall.service
    nexinfra-sshd.service
    nexinfra-report.service
    nexinfra-report.timer
)
dropins=(
    nexinfra-storage.service.d/override.conf
    nexinfra-report.service.d/override.conf
    nexinfra-report.service.d/90-isolation.conf
)
groups=(engineering qa finance sysadmins nexreport)
users=(eng01 eng02 qa01 qa02 fin01 fin02 admin01 nexreport)

trap 'rc=$?; printf "\nERROR: command failed at line %s (exit %s). If applying, partial changes may remain; inspect them before retrying.\n" "$LINENO" "$rc" >&2; exit "$rc"' ERR

step "Preflight: operating system and tools"
[[ -r /etc/os-release ]] || die "Cannot identify OS."
# shellcheck disable=SC1091
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 ]] || die "Expected Ubuntu 24.04."
[[ $(ps -p 1 -o comm=) == systemd ]] || die "systemd must be PID 1."
for cmd in systemctl systemd-analyze getent groupadd useradd install \
    truncate losetup sfdisk lsblk mkfs.ext4 blkid udevadm findmnt \
    mountpoint setfacl sshd ssh-keygen ss nft visudo logrotate nc awk sed; do
    command -v "$cmd" >/dev/null || die "Missing dependency: $cmd"
done

step "Preflight: refuse existing NexInfra state"
paths=(
    /var/lib/nexinfra /srv/nexinfra /etc/nexinfra
    /etc/ssh/sshd_config_nexinfra
    /etc/sudoers.d/nexinfra-report /etc/logrotate.d/nexinfra-report
    /etc/systemd/system/nexinfra-storage.service.d
    /etc/systemd/system/nexinfra-report.service.d
)
for unit in "${units[@]}"; do paths+=("/etc/systemd/system/$unit"); done
for account in "${users[@]}"; do paths+=("/home/$account"); done
for path in "${paths[@]}"; do
    [[ ! -e $path && ! -L $path ]] || die "Existing path: $path. Use a fresh host."
done
for group in "${groups[@]}"; do
    if getent group "$group" >/dev/null; then die "Existing group: $group"; fi
done
for account in "${users[@]}"; do
    if getent passwd "$account" >/dev/null; then die "Existing account: $account"; fi
done
if awk '$1 !~ /^#/ && $2 == "/srv/nexinfra" { found=1 } END { exit !found }' /etc/fstab; then
    die "Existing NexInfra fstab entry."
fi
[[ -z $(ss -H -ltn 'sport = :2222') ]] || die "TCP port 2222 already in use."
nft list ruleset >/dev/null
if nft list table inet nexinfra >/dev/null 2>&1; then die "Firewall table already exists."; fi

step "Preflight: configuration and public key"
[[ -r $key && -f $key ]] || die "Public key file not found."
awk 'NF { n++; if ($1 != "ssh-ed25519") bad=1 } END { exit !(n==1 && !bad) }' "$key" \
    || die "Provide exactly one plain Ed25519 PUBLIC key, not a private key."
ssh-keygen -lf "$key" >/dev/null
for file in "${units[@]}" "${dropins[@]}"; do
    [[ -f $config/systemd/$file ]] || die "Missing systemd file: $file"
done
for file in ssh/sshd_config_nexinfra sudoers/nexinfra-report \
    firewall/firewall.nft logrotate/nexinfra-report storage/fstab.template; do
    [[ -f $config/$file ]] || die "Missing configuration: $file"
done
grep -Fxq 'UUID=__FILESYSTEM_UUID__ /srv/nexinfra ext4 defaults,noauto,nofail,nodev,nosuid 0 0' \
    "$config/storage/fstab.template" || die "Unexpected fstab template."
visudo -c >/dev/null
visudo -cf "$config/sudoers/nexinfra-report" >/dev/null
# This repository's firewall file must not clear unrelated firewall rules.
if grep -Eq '^[[:space:]]*flush[[:space:]]+ruleset' "$config/firewall/firewall.nft"; then
    die "Refusing a firewall configuration that flushes the ruleset."
fi
nft -c -f "$config/firewall/firewall.nft"
[[ $mode == --apply ]] || { echo "Preflight passed; no changes made."; exit 0; }
echo "Preflight passed. Beginning fresh-host provisioning."

step "Create departmental identities"
for group in engineering qa finance sysadmins; do groupadd "$group"; done
for pair in eng01:engineering eng02:engineering qa01:qa qa02:qa \
    fin01:finance fin02:finance admin01:sysadmins; do
    account=$(echo "$pair" | cut -d: -f1)
    group=$(echo "$pair" | cut -d: -f2)
    useradd -m -g "$group" -s /bin/bash "$account"
    chmod 700 "/home/$account"
done
useradd -r -U -M -s /usr/sbin/nologin nexreport

step "Create and format ONLY a new root-owned disk image"
install -d -o root -g root -m 700 /var/lib/nexinfra
# noclobber prevents replacing an existing file even if it appeared after preflight.
(umask 077; set -o noclobber; : > "$image")
truncate -s 1G "$image"
loop=$(losetup --find --show --partscan --nooverlap "$image")
[[ $loop =~ ^/dev/loop[0-9]+$ ]] || die "Unexpected device: $loop"
losetup -j "$image" | grep -Fq "$loop:"
# No /dev/sdX or other physical disk is ever selected.
printf 'label: gpt\nstart=2048, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4\n' | sfdisk "$loop"
udevadm settle --timeout=15
part="$loop"p1
for ((i=0; i<15; i++)); do [[ -b $part ]] && break; sleep 1; done
[[ -b $part ]] || die "Partition device not found: $part"
[[ $(lsblk -ndo PKNAME "$part") == "$(basename "$loop")" ]] || die "Partition parent mismatch."
losetup -j "$image" | grep -Fq "$loop:"
mkfs.ext4 -L nexinfra-data "$part"
udevadm settle --timeout=15
uuid=$(blkid -s UUID -o value "$part")
[[ $uuid =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]] \
    || die "Invalid filesystem UUID."
install -d -o root -g root -m 755 "$mountdir"
cp -p /etc/fstab /var/lib/nexinfra/fstab.before
entry=$(sed "s/__FILESYSTEM_UUID__/$uuid/g" "$config/storage/fstab.template")
printf '\n%s\n' "$entry" >> /etc/fstab

step "Install systemd units and mount storage"
for file in "${units[@]}" "${dropins[@]}"; do
    install -D -o root -g root -m 644 "$config/systemd/$file" "/etc/systemd/system/$file"
done
systemctl daemon-reload
systemctl enable --now nexinfra-storage.service
[[ $(findmnt -n -o UUID --mountpoint "$mountdir") == "$uuid" ]] || die "Mounted filesystem UUID mismatch."

step "Configure departmental permissions and ACLs"
for department in engineering qa finance; do
    dir="$mountdir/$department"
    install -d -o root -g "$department" -m 2770 "$dir"
    chmod 2770 "$dir"
    setfacl -m g:sysadmins:rwx "$dir"
    setfacl -d -m u::rwx,g::rwx,g:sysadmins:rwx,m::rwx,o::--- "$dir"
done
install -d -o root -g sysadmins -m 2770 "$mountdir/backups"
chmod 2770 "$mountdir/backups"
install -d -o nexreport -g sysadmins -m 2770 "$mountdir/reports"
chmod 2770 "$mountdir/reports"
install -d -o root -g sysadmins -m 3770 "$mountdir/shared"
chmod 3770 "$mountdir/shared"
setfacl -m g:engineering:rwx,g:qa:rwx,g:finance:rwx,m::rwx "$mountdir/shared"
setfacl -d -m u::rwx,g::rwx,g:engineering:rwx,g:qa:rwx,g:finance:rwx,m::rwx,o::--- "$mountdir/shared"

step "Install SSH and firewall configurations"
install -d -o eng01 -g engineering -m 700 /home/eng01/.ssh
install -o eng01 -g engineering -m 600 "$key" /home/eng01/.ssh/authorized_keys_nexinfra
ssh-keygen -A
install -d -o root -g root -m 755 /run/sshd
install -o root -g root -m 600 "$config/ssh/sshd_config_nexinfra" /etc/ssh/sshd_config_nexinfra
/usr/sbin/sshd -t -f /etc/ssh/sshd_config_nexinfra
install -d -o root -g root -m 755 /etc/nexinfra
install -o root -g root -m 600 "$config/firewall/firewall.nft" /etc/nexinfra/firewall.nft
nft -c -f /etc/nexinfra/firewall.nft

step "Install log rotation and verify services"
install -o root -g root -m 644 "$config/logrotate/nexinfra-report" /etc/logrotate.d/nexinfra-report
logrotate -d /etc/logrotate.d/nexinfra-report
systemd-analyze verify /etc/systemd/system/nexinfra-storage.service \
    /etc/systemd/system/nexinfra-firewall.service \
    /etc/systemd/system/nexinfra-sshd.service \
    /etc/systemd/system/nexinfra-report.service \
    /etc/systemd/system/nexinfra-report.timer
systemctl enable --now nexinfra-firewall.service
systemctl enable --now nexinfra-sshd.service
systemctl start nexinfra-report.service
[[ -s $mountdir/reports/health.log ]] || die "No report generated."

step "Install narrowly scoped privilege delegation"
install -o root -g root -m 440 "$config/sudoers/nexinfra-report" /etc/sudoers.d/nexinfra-report
if ! visudo -c; then
    rm -f /etc/sudoers.d/nexinfra-report
    die "Sudoers validation failed; new rule removed."
fi
systemctl enable --now nexinfra-report.timer
systemctl enable --now logrotate.timer

step "Verify installed infrastructure"
if [[ -f $repo/scripts/validate.sh ]]; then
    bash "$repo/scripts/validate.sh"
else
    echo "Validation script is missing; run manual verification."
fi
echo "NexInfra provisioning finished. Verify SSH key authentication and reboot persistence separately."
echo "Do not rerun --apply on this installation."

