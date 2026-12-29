# Troubleshooting record

| Symptom | Cause or assessment | Action and verification |
| --- | --- | --- |
| hostnamectl failed with PID 1 init | Older WSL lacked active systemd | Updated WSL, verified PID 1 systemd and running system state |
| admin01 home path did not match username | Typo during user provisioning | Corrected home path and verified account and directory ownership |
| sshd validation reported missing /run/sshd | Runtime directory absent | Created the directory; persistent SSH service now prepares it before syntax validation |
| SSH connection refused on TCP 2222 | Dedicated daemon had not been started | Started instance; authenticated eng01 with public key; later created persistent unit |
| paragon could not list engineering directory | Intentional departmental permissions | Tested as eng01, admin01 and fin01 rather than weakening ACLs |
| Network-IP SSH test refused before firewall | SSH listened only on localhost | Added scoped nftables rules; test timed out afterward and drop counter increased |
| Report service appeared inactive (dead) | Intended oneshot lifecycle | Confirmed successful journal entries and generated report content |
| Storage shutdown reported already unmounted | Stop command ran when mount was already absent | Added a conditional mountpoint check before unmount. Override was confirmed; retain restart evidence for final shutdown verification |
| sudo ls with wildcard failed in report directory | Shell expands wildcard before sudo, while normal user lacks directory access | List directory as root or expand inside an authorized privileged shell |
| systemd exposure score did not improve after editing | Effective hardening options were not active | Edited override directly, reloaded systemd, checked properties, observed score 9.0 to 7.6 |
| WSL kernel and Ubuntu Pro warnings | Host environment warnings observed | Documented separately from project services; no claim that all environment warnings were resolved |

## Suggested investigation approach

1. Inspect the relevant systemd unit and effective properties.
2. Read recent unit-specific journal entries.
3. Check ownership, access, mount state and network listeners.
4. Correct the smallest responsible configuration.
5. Reload and retest; record actual output and any remaining limitation.
