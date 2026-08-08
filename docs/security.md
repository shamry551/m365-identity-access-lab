# Security and operational guidance

This is a lab accelerator, not a substitute for change control.

## Guardrails

- Use a disposable or dedicated test tenant first.
- Review the preview output before every apply run.
- Keep Conditional Access in report-only mode until sign-in results are understood.
- Maintain at least two cloud-only emergency access accounts using strong, separately controlled authentication.
- Use a dedicated operator account and consent only to the scopes needed for the current run.
- Do not commit `config/lab.psd1`, reports, exports, credentials, certificates, or screenshots containing tenant data.
- Treat the one-time password printed for a new user as sensitive. Deliver it through an approved channel and require change at first sign-in.
- PIM assignment eligibility and PIM activation policy are separate controls. Configure the two-hour activation duration, MFA, justification, approval, and notifications in the PIM role settings, then verify them manually.
- Do not grant Global Administrator for either scenario.

## Important implementation notes

Group-based license processing and Microsoft 365 service provisioning are asynchronous. A successful API response does not prove that Exchange, Teams, SharePoint, or OneDrive is ready. Validate license assignment state and retry user sign-in after propagation.

The Project Phoenix script intentionally runs separately. Sarah must activate her eligible SharePoint Administrator role first, creating an observable least-privilege workflow. The script breaks permission inheritance only on the confidential document library.

OneDrive recovery for a departed user should use an approved business-continuity process: disable sign-in, preserve the license while needed, designate an authorized owner, document access, and remove temporary access when recovery is complete.

## Rollback

Rollback is intentionally manual because deleting identity and access objects can cause data loss or lockout. In a failed lab:

1. Disable newly created Conditional Access policies.
2. Remove unintended role assignments or PIM eligibility.
3. Remove test group memberships and group license assignments.
4. Preserve SharePoint/OneDrive data until ownership and retention are confirmed.
5. Delete test users and groups only after verifying they are not reused.
