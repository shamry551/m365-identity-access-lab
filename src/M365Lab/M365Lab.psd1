@{
    RootModule = 'M365Lab.psm1'
    ModuleVersion = '1.0.0'
    GUID = '746a19aa-2024-49bd-bbc8-741ca44d4bb8'
    Author = 'M365 Identity & Access Lab contributors'
    Description = 'Idempotent helpers for Microsoft Entra ID and Microsoft 365 identity labs.'
    PowerShellVersion = '7.4'
    FunctionsToExport = @(
        'Test-M365LabConfiguration', 'Show-M365LabPlan',
        'Invoke-M365LabScenario1', 'Invoke-M365LabScenario2'
    )
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
}
