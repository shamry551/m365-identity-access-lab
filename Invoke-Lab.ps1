[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [ValidateSet('Scenario1', 'Scenario2', 'All')]
    [string]$Scenario = 'All',
    [string]$ConfigPath = (Join-Path $PSScriptRoot 'config/lab.psd1'),
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'src/M365Lab/M365Lab.psd1') -Force

$config = Import-PowerShellDataFile -Path (Resolve-Path $ConfigPath)
Test-M365LabConfiguration -Config $config

$mode = if ($Apply) { 'APPLY' } else { 'PREVIEW' }
Write-Host "Microsoft 365 lab mode: $mode" -ForegroundColor Cyan

if (-not $Apply) {
    Show-M365LabPlan -Config $config -Scenario $Scenario
    return
}

if (-not $PSCmdlet.ShouldProcess($config.TenantId, "Apply $Scenario Microsoft 365 lab configuration")) { return }

$scopes = @(
    'User.ReadWrite.All', 'Group.ReadWrite.All', 'Directory.ReadWrite.All',
    'RoleManagement.ReadWrite.Directory', 'Policy.ReadWrite.ConditionalAccess',
    'Application.Read.All', 'Organization.Read.All'
)
Connect-MgGraph -TenantId $config.TenantId -Scopes $scopes -NoWelcome

$results = [System.Collections.Generic.List[object]]::new()
if ($Scenario -in @('Scenario1', 'All')) { $results.Add((Invoke-M365LabScenario1 -Config $config)) }
if ($Scenario -in @('Scenario2', 'All')) { $results.Add((Invoke-M365LabScenario2 -Config $config)) }

$reportDirectory = Join-Path $PSScriptRoot 'artifacts'
New-Item -ItemType Directory -Path $reportDirectory -Force | Out-Null
$reportPath = Join-Path $reportDirectory ("lab-report-{0:yyyyMMdd-HHmmss}.json" -f (Get-Date))
$results | ConvertTo-Json -Depth 8 | Set-Content -Path $reportPath -Encoding utf8NoBOM
Write-Host "Completed. Non-secret report: $reportPath" -ForegroundColor Green
