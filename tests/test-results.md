# Test record

Original lab exercised on Ubuntu 24.04.1 LTS / WSL2, December 29, 2026. This is a concise reconstruction from observed terminal output and author-reported completion, not a fabricated test transcript.

| ID | Check | Evidence | Status |
| --- | --- | --- | --- |
| NXI-01 | Engineering collaboration | eng02 appended to file created by eng01; admin01 read it | Observed pass |
| NXI-02 | Department isolation | fin01 denied access to engineering | Observed pass |
| NXI-03 | Service identity writes reports | nexreport wrote a test file and reporting service produced data | Observed pass |
| NXI-04 | Storage persistence | UUID mount restored; test file survived unmount/remount and restart | Observed pass |
| NXI-05 | SSH authentication | eng01 authenticated with a public key; fin01 denied by AllowUsers | Observed pass |
| NXI-06 | Privilege delegation | eng01 restarted report service; passwordless root id denied; configuration file not writable | Observed pass |
| NXI-07 | Firewall rules | Local test succeeded; network-IP connection timed out; counters 4 accepted packets / 3 dropped packets | Observed pass |
| NXI-08 | Firewall persistence | Rules and active service observed after restart | Observed pass |
| NXI-09 | Services and timer | Storage/firewall active, SSH running, timer waiting; scheduled report at 20:30 and 20:45 | Observed pass |
| NXI-10 | Resource configuration | CPUQuotaPerSecUSec=200ms, MemoryMax=67108864, TasksMax=16; report generated | Observed pass |
| NXI-11 | Operational audit | SSH authorization and sudo reporting command found in journal | Observed pass |
| NXI-12 | Log rotation | health.log.1 preserved prior 2.3 KiB report history; new report generated at 20:57 | Observed pass |
| NXI-13 | Service hardening | Effective properties verified; intermediate exposure score 9.0 to 7.6; new report generated | Observed pass |
| NXI-14 | Final hardening / restart checks | Author reported completion; detailed final output not captured here | User-reported |
| NXI-15 | Validation script execution | Author reported success; retain actual command output if available | User-reported |
| NXI-16 | Installer syntax and collision preflight | Syntax/help checked; author reported preflight worked on existing installation | Syntax verified; preflight user-reported |
| NXI-17 | Complete fresh-host installation | No clean VM/WSL deployment result available | Pending |

## Repeatable checks

Run from the repository root on the configured lab:

~~~bash
sudo bash scripts/validate.sh | tee tests/validation-output.txt
status=${PIPESTATUS[0]}
printf 'Validation exit status: %s\n' "$status"
~~~

Do not treat a successful pipeline alone as proof that the validator passed: inspect the validator's exit status and its PASS/FAIL summary. Review the output before publishing.

Additional manual checks: authenticate over port 2222, verify the restricted sudo operation, confirm the unrelated command is not permitted with sudo policy inspection, check firewall packet counters, confirm the timer generated a report, and inspect storage shutdown/restart logs.

Fresh deployment, stress-limit enforcement, backup restore and public-network tests are not claimed as complete.
