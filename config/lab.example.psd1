@{
    TenantId       = '00000000-0000-0000-0000-000000000000'
    TenantDomain   = 'contoso.onmicrosoft.com'
    SharePointHost = 'contoso.sharepoint.com'
    PnPClientId    = '00000000-0000-0000-0000-000000000000'
    UsageLocation  = 'AU'

    # Verify the SKU in your tenant with Get-MgSubscribedSku.
    LicenseSkuPartNumber = 'SPE_E5'

    BreakGlassUserIds = @(
        '11111111-1111-1111-1111-111111111111'
        '22222222-2222-2222-2222-222222222222'
    )

    Daniel = @{
        DisplayName = 'Daniel Silva'
        UserPrincipalName = 'daniel.silva@contoso.onmicrosoft.com'
        Department = 'Security Operations'
        JobTitle = 'Cybersecurity Analyst'
        OfficeLocation = 'Melbourne'
    }

    Sarah = @{
        DisplayName = 'Sarah Fernando'
        UserPrincipalName = 'sarah.fernando@contoso.onmicrosoft.com'
        Department = 'IT Operations'
        JobTitle = 'Senior IT Support Engineer'
    }

    ProjectPhoenix = @{
        Title = 'Project Phoenix'
        Alias = 'projectphoenix'
        SensitivityLabelId = ''
        ExecutivePrincipal = 'executives@contoso.onmicrosoft.com'
    }
}
