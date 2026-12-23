## Summary

<!-- Describe what this PR changes and which host/role (dc01, dc02, fs01-win, app01, common) is affected. -->

## Type of Change

- [ ] `feat` — New role, GPO, AD object, or PowerShell script
- [ ] `fix` — Bug fix or idempotency fix
- [ ] `security` — Hardening, SOPS/age key rotation, or CI fix
- [ ] `docs` — Documentation only
- [ ] `ci` — CI/Pester test update

## Pre-Review Checklist

- [ ] PR title follows Conventional Commits (`feat(dc01): ...`)
- [ ] `.sops.yaml` contains only public `age1...` keys (never private keys)
- [ ] Every `*.sops.yml` outside `*.example` is SOPS-encrypted (`sops encrypt -i`)
- [ ] `pre-commit run --all-files` passed locally
- [ ] `PSScriptAnalyzer` and Pester unit tests pass under `pwsh`
- [ ] Intentional lab exceptions recorded in `.ci-waivers.yml` with expiry date
- [ ] Automated PR grading scorecard is green before requesting `@server2090` / `@csquinn` review

## Testing Notes

<!-- Output or summary from syntax-check, Pester, or lab VM run. -->
