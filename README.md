# Microsoft 365 Identity & Access Lab

A production-minded PowerShell lab for two Microsoft 365 scenarios:

1. Onboard **Daniel Silva** with Microsoft Entra ID, group-based Microsoft 365 E5 licensing, MFA, least-privilege security access, SharePoint, Teams, and OneDrive.
2. Give **Sarah Fernando** time-limited SharePoint administration through Privileged Identity Management (PIM), then configure a Project Phoenix site with controlled access.

The project is safe by default: every command produces a plan unless you explicitly pass `-Apply`. Conditional Access policies are created in **report-only** mode.

## What this repository automates

- Validates tenant-specific configuration before connecting.
- Creates users and security/Microsoft 365 groups idempotently.
- Adds users to the required groups.
- Assigns Microsoft 365 E5 to a group, not directly to a user.
- Creates report-only Conditional Access policies for MFA.
- Assigns the Security Reader role to the onboarding user.
- Creates a 180-day eligible SharePoint Administrator PIM assignment; activation remains time-limited by the tenant's PIM role settings.
- Provides a guarded SharePoint configuration script for Project Phoenix and its restricted library.
- Produces a timestamped JSON execution report without storing secrets.

## Prerequisites

- PowerShell 7.4 or later.
- A Microsoft 365 test tenant with Microsoft Entra ID P2 and an available Microsoft 365 E5 license.
- Permission to consent to the Graph scopes listed in [`RequiredModules.psd1`](RequiredModules.psd1).
- A PnP PowerShell app/client ID configured for your tenant. Interactive PnP authentication no longer has a shared default application.
- Two emergency access accounts excluded from Conditional Access. Never test new policies directly in enabled mode.

Install the dependencies:

```powershell
Install-PSResource -RequiredResourceFile ./RequiredModules.psd1
```

## Quick start

```powershell
Copy-Item ./config/lab.example.psd1 ./config/lab.psd1
# Edit lab.psd1 with your verified tenant values.

# Preview only; no tenant changes.
./Invoke-Lab.ps1 -Scenario All -ConfigPath ./config/lab.psd1

# Apply Entra and Microsoft 365 changes after reviewing the plan.
./Invoke-Lab.ps1 -Scenario All -ConfigPath ./config/lab.psd1 -Apply

# Configure SharePoint after Sarah activates the eligible role.
./scripts/Configure-ProjectPhoenix.ps1 -ConfigPath ./config/lab.psd1
./scripts/Configure-ProjectPhoenix.ps1 -ConfigPath ./config/lab.psd1 -Apply
```

## Recommended lab order

1. Copy and edit the example configuration.
2. Run the preview and review every proposed change.
3. Apply Scenario 1, sign in as Daniel, register MFA, and validate access.
4. Apply Scenario 2 to create Sarah's eligible assignment.
5. Sign in as Sarah and activate SharePoint Administrator in PIM with a two-hour duration.
6. Preview and apply the Project Phoenix SharePoint script.
7. Complete [`docs/validation-checklist.md`](docs/validation-checklist.md).
8. Review sign-in, audit, PIM, licensing, and SharePoint logs.

## Safety model

- No password, token, certificate, or client secret is accepted in configuration.
- The generated temporary password is shown only to the operator and is not written to reports.
- Existing users, groups, policies, and assignments are reused when they match by stable identity.
- Ambiguous duplicate objects stop the run instead of guessing.
- Conditional Access begins in `enabledForReportingButNotEnforced`.
- Deletion and rollback are deliberately not automated.

See [`docs/security.md`](docs/security.md) before using this outside a disposable lab tenant.

## Project layout

```text
config/                         Tenant-specific example configuration
docs/                           Runbook, validation, and security guidance
scripts/                        SharePoint/PnP workflow
src/M365Lab/                    Reusable PowerShell module
tests/                          Pester tests
.github/workflows/              Static checks and tests
Invoke-Lab.ps1                  Main entry point
```

## Validation and tests

```powershell
Invoke-Pester ./tests
Invoke-ScriptAnalyzer -Path . -Recurse -Settings PSGallery
```

## Scope boundaries

This repository prepares the lab configuration; it does not bypass tenant consent, PIM approval, MFA registration, license availability, or Microsoft 365 provisioning delays. OneDrive normally provisions after the user's first eligible interaction. Sensitivity labels must already exist if you choose to apply one.

## License

MIT. See [`LICENSE`](LICENSE).
