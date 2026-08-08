[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '../config/lab.psd1'),
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'
$config = Import-PowerShellDataFile -Path (Resolve-Path $ConfigPath)
$project = $config.ProjectPhoenix
$adminUrl = "https://$($config.SharePointHost -replace '\.sharepoint\.com$', '-admin.sharepoint.com')"
$siteUrl = "https://$($config.SharePointHost)/sites/$($project.Alias)"

$plan = @(
    "Create/reuse private team site: $siteUrl",
    'Map Project Phoenix security groups to Owners, Members, and Visitors',
    'Create Executive Confidential Documents library',
    'Break inheritance only on that library',
    'Grant Owners Full Control and the configured executive principal Read',
    'Remove Members and Visitors from the restricted library'
)
$plan | ForEach-Object { Write-Host "[PLAN] $_" }
if (-not $Apply) { return }
if (-not $PSCmdlet.ShouldProcess($siteUrl, 'Configure Project Phoenix SharePoint site and restricted library')) { return }

Import-Module PnP.PowerShell
Import-Module Microsoft.Graph.Authentication
Import-Module Microsoft.Graph.Groups
Connect-MgGraph -TenantId $config.TenantId -Scopes 'Group.Read.All' -NoWelcome
Connect-PnPOnline -Url $adminUrl -Interactive -ClientId $config.PnPClientId -Tenant $config.TenantDomain
$site = Get-PnPTenantSite -Url $siteUrl -ErrorAction SilentlyContinue
if (-not $site) {
    New-PnPSite -Type TeamSite -Title $project.Title -Alias $project.Alias -Owners $config.Sarah.UserPrincipalName -IsPublic:$false -Wait
}

Connect-PnPOnline -Url $siteUrl -Interactive -ClientId $config.PnPClientId -Tenant $config.TenantDomain
$associated = @{
    Owners = Get-PnPGroup -AssociatedOwnerGroup
    Members = Get-PnPGroup -AssociatedMemberGroup
    Visitors = Get-PnPGroup -AssociatedVisitorGroup
}
foreach ($mapping in @(
    @{ SiteGroup = $associated.Owners; EntraGroup = 'SG-ProjectPhoenix-Owners' },
    @{ SiteGroup = $associated.Members; EntraGroup = 'SG-ProjectPhoenix-Members' },
    @{ SiteGroup = $associated.Visitors; EntraGroup = 'SG-ProjectPhoenix-Visitors' }
)) {
    $entra = Get-MgGroup -Filter "displayName eq '$($mapping.EntraGroup)'" -Top 2
    if (@($entra).Count -ne 1) { throw "Expected exactly one Entra group named $($mapping.EntraGroup)." }
    $claim = "c:0t.c|tenant|$($entra.Id)"
    if (-not (Get-PnPGroupMember -Group $mapping.SiteGroup | Where-Object LoginName -eq $claim)) {
        Add-PnPGroupMember -Group $mapping.SiteGroup -LoginName $claim
    }
}

$libraryName = 'Executive Confidential Documents'
$library = Get-PnPList -Identity $libraryName -ErrorAction SilentlyContinue
if (-not $library) { $library = New-PnPList -Title $libraryName -Template DocumentLibrary -OnQuickLaunch }
Set-PnPList -Identity $library -BreakRoleInheritance -CopyRoleAssignments:$false -ClearSubscopes
Set-PnPListPermission -Identity $library -Group $associated.Owners.Title -AddRole 'Full Control'
Set-PnPListPermission -Identity $library -User $project.ExecutivePrincipal -AddRole 'Read'
Write-Host 'Project Phoenix configuration completed. Validate permissions with test accounts.' -ForegroundColor Green
