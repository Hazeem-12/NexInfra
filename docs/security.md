# Security design

## Threats and controls

| Risk | Lab control |
| --- | --- |
| Cross-department file access | UNIX groups, directory ownership, ACLs and private homes |
| Unauthorized SSH login | Key authentication, explicit AllowUsers, no root/password authentication on dedicated instance |
| Excessive administrator privileges | Exact sudoers command scoped to engineering |
| Connections to non-local project port | Localhost binding and scoped nftables input filter |
| Unsafe files on data storage | nodev and nosuid mount options |
| Service resource contention | CPU, memory, process and timeout configurations |
| Reporting process access beyond its purpose | Non-root service identity, NoNewPrivileges, filesystem and additional service isolation settings |
| Growing health logs | Daily log rotation with compression and seven retained archives |

The reporting service initially received a systemd exposure score of 9.0. With filesystem and kernel protections active, the recorded intermediate score was 7.6. Additional isolation settings were subsequently configured; a final score is not independently recorded in this document. Such scores assess unit configuration, not overall exploitability or production readiness.

## Explicit limitations

- The firewall is limited to NexInfra TCP port 2222; it is not a complete host firewall. Localhost binding and WSL networking do not establish a remote access solution.
- The existing standard SSH and Nginx services were not hardened or redeployed as part of NexInfra.
- The reporting directory is locally managed. Its logs are not append-only, immutable, externally retained or centralized.
- The service resource limits are configured; deliberate resource exhaustion testing was not performed.
- The seven archive retention and 5 MiB threshold depend on logrotate execution; the threshold is not a hard size cap.
- WSL/kernel-specific capabilities may differ on a VM or bare-metal server.
- The available system package updates were noted; the host is not represented as fully patched or compliance-certified.
- The backups directory does not implement a backup/restore workflow.
- No production security audit or end-to-end fresh-host installer certification was conducted.

## Before publishing

Review staged source and screenshots for private keys, tokens, passwords, host keys, machine IDs, unrelated authentication logs, Windows paths and personally identifying information. Do not commit the loop image or operational files. Keep keys and credentials external to the project. The included sudoers configuration is an example of the exact lab policy, not a general administrative grant.
