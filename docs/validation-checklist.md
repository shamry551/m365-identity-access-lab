# Validation checklist

Record evidence without placing passwords, tokens, or personal data in this repository.

## Scenario 1 - Daniel Silva

- [ ] User is active in Microsoft Entra and Microsoft 365 admin centers.
- [ ] User belongs to all four intended groups; no permissions were assigned ad hoc.
- [ ] Microsoft 365 E5 is inherited from `SG-LIC-M365-E5-SOC` and has no assignment errors.
- [ ] MFA registration is completed.
- [ ] Report-only Conditional Access results are reviewed before enabling the policy.
- [ ] Outlook, Teams, SharePoint, and OneDrive work after provisioning completes.
- [ ] Security dashboards are readable.
- [ ] Tenant-wide security and directory changes are denied.
- [ ] OneDrive anonymous links are unavailable and external sharing follows tenant policy.

## Scenario 2 - Sarah Fernando

- [ ] Sarah starts as a normal user without an active admin role.
- [ ] SharePoint Administrator appears as eligible in PIM.
- [ ] Activation requires MFA and justification and lasts no longer than two hours.
- [ ] SharePoint admin center is unavailable before activation, available during it, and unavailable after expiry.
- [ ] Project Phoenix Owners, Members, and Visitors have the intended site permissions.
- [ ] Members can edit normal project documents.
- [ ] Members and Visitors cannot discover or open `Executive Confidential Documents`.
- [ ] The configured executive principal can read the restricted library.
- [ ] Former-user OneDrive recovery is documented, approved, time-limited, and removed afterward.
- [ ] PIM, Entra audit, sign-in, and SharePoint audit records exist.

## Conditional Access promotion gate

- [ ] At least several days of report-only sign-in results have been reviewed.
- [ ] Emergency access accounts were tested and excluded by object ID.
- [ ] Service accounts and workload identities were assessed separately.
- [ ] Stakeholders approved enforcement and a rollback owner is named.
- [ ] The policy is enabled in a controlled change window.
