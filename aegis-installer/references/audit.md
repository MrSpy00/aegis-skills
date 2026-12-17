# Fleet Audit

Read-only audit of every AI client on this machine: which clients exist, which
skills each one can resolve, and whether any symlink is dead.

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/audit.ps1
```

Exit code is `0` when no broken link and no missing canonical skill was found,
`1` otherwise. The script writes nothing; it only reports.
