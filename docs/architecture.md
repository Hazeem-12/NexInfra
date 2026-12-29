# Architecture

![NexInfra monochrome architecture](architecture.png)

## Components and boundaries

NexInfra runs inside Ubuntu 24.04 LTS on WSL2. The Windows host and existing SSH port 22/Nginx port 80 are outside the project's configuration boundary.

- **Identity plane:** local Engineering, QA, Finance and System Administration groups. Engineering users are eng01/eng02; QA users qa01/qa02; Finance users fin01/fin02; System Administration user admin01. nexreport is a restricted service identity.
- **Access plane:** dedicated SSH instance on 127.0.0.1:2222; only eng01 is enrolled for lab SSH. The nftables input rules accept IPv4 localhost traffic to the port and drop other traffic to that port. Existing unrelated traffic policies are not rewritten.
- **Storage plane:** a protected 1 GiB image at /var/lib/nexinfra/nexinfra.img is exposed through a dynamically selected loop device, partitioned with GPT, formatted as ext4 and mounted at /srv/nexinfra by UUID.
- **Data plane:** departmental folders use group ownership and default ACLs. Shared uses SGID, sticky bit and named group ACLs; backups is administrators-only; reports is owned by nexreport and grouped under sysadmins.
- **Service plane:** systemd starts storage, firewall, SSH and report timer. The report service depends on storage, runs unprivileged, appends a timestamped report and exits. Engineering can request exactly a report service restart through sudoers.
- **Observability:** journald records service, SSH and sudo events. The report timer runs every 15 minutes while WSL is active; logrotate retains up to seven previous archives.

## Dependency and data flow

| Source | Destination | Relationship |
| --- | --- | --- |
| Storage service | ext4 mount | Attaches loop image, mounts by UUID |
| Firewall service | SSH service | SSH requires and follows firewall service |
| Local eng01 | SSH | Public key authentication |
| Engineering group | systemctl | Exact sudoers command for report restart |
| Report timer | report service | Scheduled trigger |
| Report service | /srv/nexinfra/reports/health.log | Appends health observations |
| SSH, sudo, systemd | system journal | Operational events |
| logrotate | report archives | Rotates local reports |

The diagram is a logical architecture, not a topology of publicly reachable hosts.
