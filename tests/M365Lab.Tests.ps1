$modulePath = Join-Path $PSScriptRoot '../src/M365Lab/M365Lab.psd1'
Import-Module $modulePath -Force

Describe 'M365 Lab configuration validation' {
    BeforeEach {
        $script:valid = @{
            TenantId = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
            TenantDomain = 'lab.example.com'
            SharePointHost = 'lab.sharepoint.com'
            PnPClientId = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
            UsageLocation = 'AU'
            LicenseSkuPartNumber = 'SPE_E5'
            BreakGlassUserIds = @('c1111111-1111-1111-1111-111111111111','d2222222-2222-2222-2222-222222222222')
            Daniel = @{ UserPrincipalName='daniel@lab.example.com' }
            Sarah = @{ UserPrincipalName='sarah@lab.example.com' }
            ProjectPhoenix = @{ Alias='projectphoenix' }
        }
    }

    It 'accepts a complete non-example configuration' {
        Test-M365LabConfiguration -Config $valid | Should -BeTrue
    }

    It 'rejects placeholder tenant values' {
        $valid.TenantDomain = 'contoso.onmicrosoft.com'
        { Test-M365LabConfiguration -Config $valid } | Should -Throw
    }

    It 'requires two emergency access accounts' {
        $valid.BreakGlassUserIds = @('c1111111-1111-1111-1111-111111111111')
        { Test-M365LabConfiguration -Config $valid } | Should -Throw
    }
}
