# Implementation and operations

## Build phases

1. Inventory OS, systemd, CPU, memory, disks and networking.
2. Create departmental groups, seven employee accounts and a non-login nexreport service identity.
3. Provision a 1 GiB sparse image, GPT partition and ext4; mount by UUID with nodev and nosuid.
4. Apply ownership, departmental isolation, SGID, sticky bit and ACLs; test allowed and denied access.
5. Configure an independent localhost SSH service and delegate only reporting-service restart.
6. Create a scoped nftables table, test accepted/dropped packets and restore rules at service startup.
7. Schedule health reporting every 15 minutes and limit the reporting service to 20% of one logical CPU, 64 MiB of memory, 16 tasks and a 30-second start timeout.
8. Inspect authentication and sudo records; archive health logs through logrotate.
9. Apply reporting service sandboxing, check its effective settings and make storage shutdown conditional.
10. Export the configuration, create deployment and validation scripts, and prepare documentation.

## Operational commands

Check current state:

~~~bash
systemctl list-units 'nexinfra-*' --all --no-pager
findmnt /srv/nexinfra
sudo nft list table inet nexinfra
systemctl list-timers --all --no-pager | grep nexinfra
~~~

Check effective reporting limits and isolation:

~~~bash
systemctl show nexinfra-report.service   -p CPUQuotaPerSecUSec -p MemoryMax -p TasksMax   -p ProtectSystem -p ProtectHome -p PrivateTmp
~~~

Inspect logs as administrator:

~~~bash
sudo journalctl -u nexinfra-sshd.service -n 20 --no-pager
sudo journalctl -u nexinfra-report.service -n 20 --no-pager
sudo journalctl _COMM=sudo -n 20 --no-pager
sudo ls -lh /srv/nexinfra/reports/
~~~

A oneshot report service is normally inactive after successful completion. Check its last execution status and the report timestamp instead of expecting it to remain running.

## Configuration management

The configs directory contains exported source copies, not the live configuration. The installer sets ownership and permissions when installing them. The fstab template uses a UUID placeholder because filesystem UUIDs differ between deployments. Keep private SSH keys, disk images and unredacted logs outside Git.

The installer is fresh-host only. Its check mode does not provision anything. Its apply mode must be tested in a clean disposable instance, not on the already configured lab. Partial provisioning failures require manual inspection; no automatic rollback is implemented.
