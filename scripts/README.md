# KECY AI - Scripts

Cross-platform dev helpers and utilities.

- `preflight.ps1`: Run Windows host checks (virtualization, WSL, Docker, Compose).
- `start.ps1`: Canonical startup entrypoint with profile support.
- `stop.ps1`: Stop local stack.
- `start-cloudflare-demo.ps1`: Start stack with Cloudflare Quick Tunnel and print the public demo URL.

## Startup Profiles

```powershell
.\scripts\start.ps1 -Profile base
.\scripts\start.ps1 -Profile autostart
.\scripts\start.ps1 -Profile hardware
.\scripts\start.ps1 -Profile hardware-autostart
```

Options:
- `-SkipPreflight`: skip preflight checks.
- `-NoBrowser`: do not auto-open the UI.
