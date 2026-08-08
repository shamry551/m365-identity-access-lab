Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Test-M365LabConfiguration {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Config)

    $required = 'TenantId', 'TenantDomain', 'SharePointHost', 'PnPClientId', 'UsageLocation', 'LicenseSkuPartNumber', 'BreakGlassUserIds', 'Daniel', 'Sarah', 'ProjectPhoenix'
    foreach ($key in $required) {
        if (-not $Config.ContainsKey($key) -or $null -eq $Config[$key] -or [string]::IsNullOrWhiteSpace([string]$Config[$key])) {
            throw "Missing configuration value: $key"
        }
    }
    foreach ($idName in 'TenantId', 'PnPClientId') {
        $parsed = [guid]::Empty
        if (-not [guid]::TryParse([string]$Config[$idName], [ref]$parsed) -or $parsed -eq [guid]::Empty) {
            throw "$idName must be a real, non-empty GUID."
        }
    }
    if (@($Config.BreakGlassUserIds).Count -lt 2) { throw 'Configure at least two emergency access user object IDs.' }
    foreach ($person in 'Daniel', 'Sarah') {
        if ([string]$Config[$person].UserPrincipalName -notmatch '^[^@]+@[^@]+$') { throw "$person has an invalid UserPrincipalName." }
    }
    if ($Config.TenantDomain -match '^contoso\.' -or $Config.SharePointHost -match '^contoso\.') {
        throw 'Replace the example contoso tenant values before applying.'
    }
    $true
}

function Show-M365LabPlan {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Config, [Parameter(Mandatory)][string]$Scenario)
    $steps = [System.Collections.Generic.List[string]]::new()
    if ($Scenario -in @('Scenario1', 'All')) {
        $steps.Add("Create/reuse user $($Config.Daniel.UserPrincipalName)")
        $steps.Add('Create/reuse four onboarding groups and memberships')
        $steps.Add("Assign $($Config.LicenseSkuPartNumber) to SG-LIC-M365-E5-SOC")
        $steps.Add('Create report-only MFA Conditional Access policy')
        $steps.Add('Assign Security Reader using least privilege')
    }
    if ($Scenario -in @('Scenario2', 'All')) {
        $steps.Add("Create/reuse user $($Config.Sarah.UserPrincipalName)")
        $steps.Add('Create/reuse five privileged/project groups')
        $steps.Add('Create eligible, time-bound SharePoint Administrator assignment')
        $steps.Add('Create report-only admin MFA Conditional Access policy')
        $steps.Add('Leave SharePoint provisioning for the guarded PnP script after PIM activation')
    }
    $steps | ForEach-Object { Write-Host "[PLAN] $_" }
}

function New-RandomTemporaryPassword {
    $bytes = [byte[]]::new(18)
    [Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
    'T!' + [Convert]::ToBase64String($bytes).Replace('/', 'a').Replace('+', 'B').Substring(0, 20) + '9z'
}

function Get-SingleMgObject {
    param([Parameter(Mandatory)][object[]]$Items, [Parameter(Mandatory)][string]$Description)
    $itemsArray = @($Items)
    if ($itemsArray.Count -gt 1) { throw "Multiple objects matched $Description. Resolve duplicates before rerunning." }
    if ($itemsArray.Count -eq 1) { return $itemsArray[0] }
    $null
}

function Ensure-MgLabUser {
    param([hashtable]$Person, [string]$UsageLocation)
    $upn = $Person.UserPrincipalName.Replace("'", "''")
    $user = Get-SingleMgObject -Items @(Get-MgUser -Filter "userPrincipalName eq '$upn'" -Property '*') -Description $Person.UserPrincipalName
    if ($user) { return [pscustomobject]@{ Object = $user; Status = 'Existing'; TemporaryPassword = $null } }
    $password = New-RandomTemporaryPassword
    $nickname = ($Person.UserPrincipalName -split '@')[0] -replace '[^a-zA-Z0-9._-]', ''
    $parameters = @{
        AccountEnabled = $true; DisplayName = $Person.DisplayName; UserPrincipalName = $Person.UserPrincipalName
        MailNickname = $nickname; UsageLocation = $UsageLocation; Department = $Person.Department; JobTitle = $Person.JobTitle
        PasswordProfile = @{ Password = $password; ForceChangePasswordNextSignIn = $true }
    }
    if ($Person.ContainsKey('OfficeLocation') -and $Person.OfficeLocation) { $parameters.OfficeLocation = $Person.OfficeLocation }
    $user = New-MgUser @parameters
    Write-Warning "Temporary password for $($Person.UserPrincipalName): $password (shown once; deliver securely)"
    [pscustomobject]@{ Object = $user; Status = 'Created'; TemporaryPassword = '[shown to operator only]' }
}

function Ensure-MgLabGroup {
    param([string]$DisplayName, [ValidateSet('Security','Microsoft365')][string]$Type)
    $escaped = $DisplayName.Replace("'", "''")
    $group = Get-SingleMgObject -Items @(Get-MgGroup -Filter "displayName eq '$escaped'" -Property Id,DisplayName,SecurityEnabled,MailEnabled) -Description $DisplayName
    if ($group) { return $group }
    $nickname = ($DisplayName.ToLowerInvariant() -replace '[^a-z0-9]', '')
    if ($Type -eq 'Microsoft365') {
        return New-MgGroup -DisplayName $DisplayName -Description 'Managed by M365 Identity & Access Lab' -GroupTypes @('Unified') -MailEnabled -MailNickname $nickname -SecurityEnabled:$false -Visibility 'Private'
    }
    New-MgGroup -DisplayName $DisplayName -Description 'Managed by M365 Identity & Access Lab' -GroupTypes @() -MailEnabled:$false -MailNickname $nickname -SecurityEnabled
}

function Ensure-MgLabMember {
    param([string]$GroupId, [string]$DirectoryObjectId)
    $exists = Get-MgGroupMember -GroupId $GroupId -All | Where-Object Id -eq $DirectoryObjectId
    if (-not $exists) { New-MgGroupMemberByRef -GroupId $GroupId -OdataId "https://graph.microsoft.com/v1.0/directoryObjects/$DirectoryObjectId" }
}

function Ensure-MgLabGroupLicense {
    param([string]$GroupId, [string]$SkuPartNumber)
    $sku = Get-SingleMgObject -Items @(Get-MgSubscribedSku -All | Where-Object SkuPartNumber -eq $SkuPartNumber) -Description "license SKU $SkuPartNumber"
    if (-not $sku) { throw "License SKU $SkuPartNumber is not available in this tenant." }
    $group = Get-MgGroup -GroupId $GroupId -Property AssignedLicenses
    if ($group.AssignedLicenses.SkuId -notcontains $sku.SkuId) {
        Set-MgGroupLicense -GroupId $GroupId -AddLicenses @(@{ SkuId = $sku.SkuId }) -RemoveLicenses @() | Out-Null
    }
}

function Ensure-MgLabConditionalAccessPolicy {
    param([string]$Name, [string]$TargetGroupId, [string[]]$ExcludedUserIds, [int]$SignInFrequencyHours)
    $escaped = $Name.Replace("'", "''")
    $existing = Get-SingleMgObject -Items @(Get-MgIdentityConditionalAccessPolicy -Filter "displayName eq '$escaped'") -Description $Name
    if ($existing) { return $existing }
    $body = @{
        displayName = $Name
        state = 'enabledForReportingButNotEnforced'
        conditions = @{
            clientAppTypes = @('all')
            applications = @{ includeApplications = @('All') }
            users = @{ includeGroups = @($TargetGroupId); excludeUsers = @($ExcludedUserIds) }
        }
        grantControls = @{ operator = 'OR'; builtInControls = @('mfa') }
        sessionControls = @{ signInFrequency = @{ value = $SignInFrequencyHours; type = 'hours'; isEnabled = $true } }
    }
    New-MgIdentityConditionalAccessPolicy -BodyParameter $body
}

function Ensure-MgLabDirectoryRoleAssignment {
    param([string]$PrincipalId, [string]$RoleName)
    $role = Get-SingleMgObject -Items @(Get-MgRoleManagementDirectoryRoleDefinition -Filter "displayName eq '$RoleName'") -Description "role $RoleName"
    if (-not $role) { throw "Role not found: $RoleName" }
    $assignment = Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '$PrincipalId' and roleDefinitionId eq '$($role.Id)'"
    if (-not $assignment) {
        New-MgRoleManagementDirectoryRoleAssignment -BodyParameter @{ PrincipalId = $PrincipalId; RoleDefinitionId = $role.Id; DirectoryScopeId = '/' } | Out-Null
    }
}

function Ensure-MgLabPimEligibility {
    param([string]$PrincipalId, [string]$RoleName)
    $role = Get-SingleMgObject -Items @(Get-MgRoleManagementDirectoryRoleDefinition -Filter "displayName eq '$RoleName'") -Description "role $RoleName"
    if (-not $role) { throw "Role not found: $RoleName" }
    $existing = Get-MgRoleManagementDirectoryRoleEligibilitySchedule -Filter "principalId eq '$PrincipalId' and roleDefinitionId eq '$($role.Id)'"
    if ($existing) { return }
    New-MgRoleManagementDirectoryRoleEligibilityScheduleRequest -BodyParameter @{
        Action = 'adminAssign'; PrincipalId = $PrincipalId; RoleDefinitionId = $role.Id; DirectoryScopeId = '/'
        Justification = 'Eligible assignment for controlled SharePoint administration lab'
        ScheduleInfo = @{
            StartDateTime = (Get-Date).ToUniversalTime()
            Expiration = @{ Type = 'afterDateTime'; EndDateTime = (Get-Date).ToUniversalTime().AddDays(180) }
        }
    } | Out-Null
}

function Invoke-M365LabScenario1 {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Config)
    $userResult = Ensure-MgLabUser -Person $Config.Daniel -UsageLocation $Config.UsageLocation
    $groups = @{
        License = Ensure-MgLabGroup 'SG-LIC-M365-E5-SOC' 'Security'
        Mfa = Ensure-MgLabGroup 'SG-CA-MFA-Required' 'Security'
        Collaboration = Ensure-MgLabGroup 'M365-Security-Operations' 'Microsoft365'
        SecurityRead = Ensure-MgLabGroup 'SG-Security-ReadOnly-Access' 'Security'
    }
    $groups.Values | ForEach-Object { Ensure-MgLabMember -GroupId $_.Id -DirectoryObjectId $userResult.Object.Id }
    Ensure-MgLabGroupLicense -GroupId $groups.License.Id -SkuPartNumber $Config.LicenseSkuPartNumber
    Ensure-MgLabConditionalAccessPolicy -Name 'CA-Require-MFA-SOC-Users' -TargetGroupId $groups.Mfa.Id -ExcludedUserIds $Config.BreakGlassUserIds -SignInFrequencyHours 12 | Out-Null
    Ensure-MgLabDirectoryRoleAssignment -PrincipalId $userResult.Object.Id -RoleName 'Security Reader'
    [pscustomobject]@{ Scenario = 1; User = $Config.Daniel.UserPrincipalName; UserStatus = $userResult.Status; Groups = @($groups.Values.DisplayName); ConditionalAccess = 'Report-only'; Role = 'Security Reader' }
}

function Invoke-M365LabScenario2 {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Config)
    $userResult = Ensure-MgLabUser -Person $Config.Sarah -UsageLocation $Config.UsageLocation
    $groupSpecs = @{
        Pim = 'SG-PIM-SharePoint-Admins'; Owners = 'SG-ProjectPhoenix-Owners'; Members = 'SG-ProjectPhoenix-Members'
        Visitors = 'SG-ProjectPhoenix-Visitors'; OneDrive = 'SG-OneDrive-Support'
    }
    $groups = @{}
    foreach ($key in $groupSpecs.Keys) { $groups[$key] = Ensure-MgLabGroup $groupSpecs[$key] 'Security' }
    Ensure-MgLabMember -GroupId $groups.Pim.Id -DirectoryObjectId $userResult.Object.Id
    Ensure-MgLabMember -GroupId $groups.Owners.Id -DirectoryObjectId $userResult.Object.Id
    Ensure-MgLabMember -GroupId $groups.OneDrive.Id -DirectoryObjectId $userResult.Object.Id
    Ensure-MgLabPimEligibility -PrincipalId $userResult.Object.Id -RoleName 'SharePoint Administrator'
    Ensure-MgLabConditionalAccessPolicy -Name 'CA-Admin-MFA-Compliant-Device' -TargetGroupId $groups.Pim.Id -ExcludedUserIds $Config.BreakGlassUserIds -SignInFrequencyHours 4 | Out-Null
    [pscustomobject]@{ Scenario = 2; User = $Config.Sarah.UserPrincipalName; UserStatus = $userResult.Status; Groups = @($groups.Values.DisplayName); ConditionalAccess = 'Report-only'; PimRole = 'SharePoint Administrator (eligible)' }
}

Export-ModuleMember -Function Test-M365LabConfiguration, Show-M365LabPlan, Invoke-M365LabScenario1, Invoke-M365LabScenario2
