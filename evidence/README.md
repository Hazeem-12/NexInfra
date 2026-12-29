# NexInfra implementation evidence

Actual terminal captures from the Ubuntu 24.04 LTS / WSL2 lab on 29 December 2026. These selected screenshots are unmodified copies with descriptive filenames; no output was fabricated. They show the implementation and testing process, not a production deployment.

The evidence is organized by technical outcome rather than exact capture time. Local lab usernames, hostname and private network addresses are retained. Screenshots containing unrelated personal paths, machine identifiers, SSH fingerprints, redundant output and broad system logs were excluded from this selection. Review these images before changing repository visibility.

## Evidence index

### GPT partition provisioning

The 1 GiB file-backed loop device is partitioned with GPT; lsblk shows the new partition.

[View screenshot](screenshots/01-gpt-disk-partition.webp)

### Persistent storage after restart

The enabled storage service mounts ext4 with nodev and nosuid, and the persistence-test file remains readable.

[View screenshot](screenshots/02-persistent-storage.png)

### Departmental ACLs and collaboration

Default ACLs, SGID and shared-directory sticky bit are visible; a second engineering user appends data and an administrator reads it.

[View screenshot](screenshots/03-department-acls.png)

### SSH session and departmental isolation

The authenticated engineering user can list engineering and shared storage, but finance access is denied. The visible IP is a private WSL lab address.

[View screenshot](screenshots/04-ssh-access-isolation.png)

### Restricted sudo and protected service unit

The permitted service restart exits 0; arbitrary sudo is blocked without authentication, and the service unit is not writable by the engineering account.

[View screenshot](screenshots/05-restricted-sudo.png)

### Scoped nftables traffic filtering

Local TCP 2222 connection works while the non-loopback destination times out; counters show four accepted and three dropped packets. This is not a host-wide deny policy.

[View screenshot](screenshots/06-firewall-traffic-test.png)

### Scheduled reporting and resource limits

The report timer, 20% CPU quota, 64 MiB memory cap, 16-task limit and successful report journal entries are visible.

[View screenshot](screenshots/07-report-timer-resource-limits.webp)

### Infrastructure startup

Storage and firewall oneshot services, dedicated SSH service and reporting timer are enabled and active after startup.

[View screenshot](screenshots/08-enabled-systemd-units.webp)

### Log rotation and resumed reporting

The rotated health.log.1 contains the earlier report and the new health.log receives a fresh report. Logrotate timer is enabled. A later unprivileged shell glob fails; that does not invalidate the earlier observed rotation.

[View screenshot](screenshots/09-log-rotation.webp)

### Initial systemd exposure assessment

The initial reporting-service systemd-analyze security score is 9.0 (UNSAFE).

[View screenshot](screenshots/10-hardening-before.png)

### Intermediate hardening

Filesystem, home and kernel protections accompany a reduced reporting-service exposure score of 7.6.

[View screenshot](screenshots/11-hardening-intermediate.png)

### Final observed hardening and SSH policy

The reporting-service exposure score is 3.8 (OK); the dedicated SSH configuration allows public-key authentication, disables password and root login, and listens on loopback. Sudoers syntax also passes.

[View screenshot](screenshots/12-hardening-final.png)

## Validation status

The committed [validation output](../tests/validation-output.txt) records 41 passed and zero failed checks. The original script had an exit-statement error caused by a duplicate copy. After the duplicate was removed, a new terminal capture showed all 41 checks passing with no visible exit error. The corrected script was pushed in commit `2ec6979`.

[View final validation screenshot](screenshots/13-validation-summary.png). The screenshot does not explicitly print the shell exit code.

The systemd exposure assessment improved from 9.0 to 7.6 to 3.8; lower values indicate more enabled hardening according to the tool's heuristic, not a guarantee of security. The full installer has not yet been tested on a clean host.

## Architecture

See [architecture diagram](../docs/architecture.png) and [implementation notes](../docs/implementation.md). The architecture diagram remains the preferred portfolio visual.
