# NexInfra

**Lab results:** 41/41 automated infrastructure checks passed · 13 documented screenshots · Reporting-service exposure score improved from 9.0 to 3.8 (systemd heuristic; lower is better).

[Implementation evidence](evidence/README.md) | [Final validation screenshot](evidence/screenshots/13-validation-summary.png) | [Validation output](tests/validation-output.txt)

**Secure Linux infrastructure and automation lab**

NexInfra models a small organization's internal Linux server. It combines departmental access control, persistent storage, secure administration, service automation and operational reporting on Ubuntu 24.04 LTS under WSL2.

The aim is to replace manual, unrestricted server administration with controlled, repeatable operations that can be inspected and tested.

![NexInfra architecture: localhost SSH, department ACLs, persistent storage, reporting and logs](docs/architecture.png)

## What the infrastructure does

- Models Engineering, QA, Finance and System Administration with seven employee accounts and one non-login reporting account.
- Provides a dedicated 1 GiB file-backed GPT disk with an ext4 partition, UUID-based mounting and systemd-managed startup.
- Enforces departmental access using UNIX groups, ownership, SGID, sticky-bit and default ACL policies.
- Provides a separate key-only OpenSSH instance on localhost TCP 2222, with a project-scoped nftables filter.
- Delegates exactly one root operation to the engineering group: restarting the health reporting service.
- Collects system uptime, load, memory, swap and storage utilization every 15 minutes through a systemd timer.
- Applies resource limits, service isolation, journal inspection and health-log rotation.

## Technology stack

| Area | Implementation |
| --- | --- |
| Platform | Ubuntu 24.04 LTS / WSL2 |
| Identity and access | UNIX users, groups, ACL, sudoers |
| Storage | losetup, GPT, ext4, UUID, fstab |
| Network | OpenSSH, nftables |
| Automation | Bash, systemd services and timers |
| Observability | journalctl, health reports, logrotate |
| Validation | Bash checks and manual positive/negative tests |

## Repository layout

    NexInfra/
    ├── README.md
    ├── .gitignore
    ├── configs/
    │   ├── firewall/
    │   ├── logrotate/
    │   ├── ssh/
    │   ├── storage/
    │   ├── sudoers/
    │   └── systemd/
    ├── scripts/
    │   ├── setup.sh
    │   └── validate.sh
    ├── docs/
    │   ├── architecture.png
    │   ├── architecture.md
    │   ├── implementation.md
    │   ├── security.md
    │   └── troubleshooting.md
    ├── tests/
    │   └── test-results.md
    └── evidence/

## Deployment

The manually configured WSL2 lab was exercised with real positive and negative tests. The installer was authored afterward and its Bash syntax, help and existing-installation preflight were checked. **A complete fresh-host deployment is pending independent end-to-end testing.**

Use a disposable, fresh Ubuntu 24.04 installation with systemd, root access and at least 1 GiB of free storage. Do not apply the installer to an existing NexInfra installation or a production server.

Install prerequisites on that fresh target:

~~~bash
sudo apt update
sudo apt install util-linux e2fsprogs acl openssh-server nftables     logrotate sudo netcat-openbsd iproute2
~~~

Prepare a dedicated Ed25519 public key on the client. Keep its private key on the client and do not commit either key to this repository. Transfer only the public key to a known path on the target.

From the repository root, inspect the installer and its configuration files, then run:

~~~bash
bash -n scripts/setup.sh
sudo bash scripts/setup.sh --check /path/to/eng01.pub
~~~

Only on a clean authorized test system, after preflight passes:

~~~bash
sudo bash scripts/setup.sh --apply /path/to/eng01.pub
sudo bash scripts/validate.sh
~~~

The installer only provisions a newly created, file-backed loop device. It refuses known existing NexInfra paths and identities, but it is not transactional across all provisioning stages: on failure, inspect partial state before proceeding. No automatic rollback is provided.

## Operating the lab

~~~bash
systemctl list-units 'nexinfra-*' --all --no-pager
systemctl list-timers --all --no-pager | grep nexinfra
findmnt /srv/nexinfra
sudo nft list table inet nexinfra
sudo journalctl -u nexinfra-report.service -n 10 --no-pager
sudo tail -n 15 /srv/nexinfra/reports/health.log
~~~

To demonstrate SSH locally from a client with the appropriate private key:

~~~bash
ssh -p 2222 -i /path/to/eng01-private-key -o IdentitiesOnly=yes eng01@127.0.0.1
~~~

From the authenticated engineering account, execute the one delegated operation:

~~~bash
sudo -n /usr/bin/systemctl restart nexinfra-report.service
~~~

## Validation highlights

| Check | Result from the original lab |
| --- | --- |
| Department collaboration / cross-department denial | Observed |
| Storage mounted after WSL restart | Observed |
| Key-only SSH login / unauthorized account denied | Observed |
| Narrow sudo delegation / unprivileged root command denied | Observed |
| Firewall accepts localhost, drops network-IP connection | Observed |
| Scheduled reports and resource configuration | Observed |
| Log rotation preserves history, new report generated | Observed |
| Reporting hardening score 9.0 → 7.6 (lower is better) | Observed intermediate result |
| Validation script and installer collision preflight | Author-reported pass |
| Installer fresh-host end-to-end test | Pending |

See the [test record](tests/test-results.md) for scope and evidence. The score is a systemd exposure heuristic, not a percentage of vulnerabilities eliminated.

## Technical documentation

- [Architecture](docs/architecture.md)
- [Implementation and operations](docs/implementation.md)
- [Security design and limitations](docs/security.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Evidence guide](evidence/README.md)

## Scope and limitations

NexInfra is an enterprise-inspired **learning lab**, not a production deployment. SSH is intentionally bound to localhost. The firewall governs project port 2222 rather than all host traffic; existing services and Windows networking are outside its scope. WSL startup is not equivalent to Windows boot or a continuously available cloud VM. Reports and journals are local operational records, not tamper-resistant centralized audit logs. The backups directory is provisioned but automated backups and restore testing are outside this version.

**Author:** Hazeem Olamilekan Akano — DevOps and Cloud learning project.
