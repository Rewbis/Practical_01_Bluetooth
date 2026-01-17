<#
.SYNOPSIS
    ASP.NET Core Troubleshooter Wizard
.DESCRIPTION
    Interactive CLI tool to diagnose common ASP.NET Core startup errors on Azure and IIS.
    Based on: https://learn.microsoft.com/en-gb/aspnet/core/test/troubleshoot-azure-iis?view=aspnetcore-10.0
#>

function Show-Menu {
    Clear-Host
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host "   ASP.NET Core Troubleshooter (Azure/IIS)   " -ForegroundColor Cyan
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host "Select an error code or action:"
    Write-Host ""
    Write-Host "Common Startup Errors:" -ForegroundColor Yellow
    Write-Host "1.  403.14 - Forbidden (Dir logic/Web.config)"
    Write-Host "2.  500.30 - In-Process Startup Failure"
    Write-Host "3.  500.31 - Failed to Find Native Dependencies"
    Write-Host "4.  500.32 - Failed to Load DLL (Bitness)"
    Write-Host "5.  500.33 - Request Handler Load Failure"
    Write-Host "6.  500.34/35 - Mixed/Multiple In-Process Apps"
    Write-Host "7.  500.36 - Out-Of-Process Handler Load Failure"
    Write-Host "8.  500.37 - Startup Time Limit Exceeded"
    Write-Host "9.  500.38 - App DLL Not Found (Single-file)"
    Write-Host "10. 502.5  - Process Failure"
    Write-Host "11. 0x800700c1 - Bad Image Format (Bitness)"
    Write-Host "12. 0x800701b1 - Service Failed to Load (Null service)"
    Write-Host ""
    Write-Host "Tools & Checks:" -ForegroundColor Green
    Write-Host "S.  Search Online (MS Learn / StackOverflow)"
    Write-Host "C.  Run System Checks (dotnet --info, Event Log)"
    Write-Host "Q.  Quit"
    Write-Host "=============================================" -ForegroundColor Cyan
}

function Show-Solution {
    param ( [string]$Title, [string]$Content )
    Write-Host ""
    Write-Host "ERROR: $Title" -ForegroundColor Red
    Write-Host "--------------------------------------------------"
    Write-Host $Content -ForegroundColor White
    Write-Host "--------------------------------------------------"
    Write-Host "Press any key to return to menu..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Open-Search {
    $query = Read-Host "Enter error message or code to search"
    if (-not [string]::IsNullOrWhiteSpace($query)) {
        $encoded = [System.Web.HttpUtility]::UrlEncode($query)
        $urlMS = "https://learn.microsoft.com/en-us/search/?terms=$encoded&category=Documentation"
        $urlSO = "https://stackoverflow.com/search?q=$encoded+%5Basp.net-core%5D"
        
        Write-Host "Opening search results..."
        Start-Process $urlMS
        Start-Process $urlSO
    }
    Pause
}

function Run-SystemChecks {
    Write-Host "`n--- Checking .NET SDKs and Runtimes ---" -ForegroundColor Yellow
    dotnet --info

    Write-Host "`n--- Checking Recent Application Event Logs (Source: IIS AspNetCore Module V2) ---" -ForegroundColor Yellow
    try {
        $events = Get-WinEvent -FilterHashtable @{LogName = 'Application'; ProviderName = 'IIS AspNetCore Module V2' } -MaxEvents 5 -ErrorAction Stop
        foreach ($evt in $events) {
            Write-Host "[$($evt.TimeCreated)] ID: $($evt.Id) - $($evt.Message)" -ForegroundColor Gray
        }
    }
    catch {
        Write-Host "No recent events found or unable to access Event Log (Run as Admin for full access)." -ForegroundColor DarkGray
    }
    
    Write-Host "`n--- Check Complete ---" -ForegroundColor Green
    Write-Host "Press any key to continue..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# --- Knowledge Base Data ---
$kb = @{
    "1"  = @{ Title = "403.14 - Forbidden"; Content = "CAUSE: Deployment issues, missing web.config, or wrong path.`n`nFIX:`n1. Check if web.config exists in deployment folder.`n2. Azure: Verify path is D:\home\site\wwwroot.`n3. IIS: Verify Physical Path in Basic Settings." }
    "2"  = @{ Title = "500.30 - In-Process Startup Failure"; Content = "CAUSE: App misconfiguration, missing shared framework, or Key Vault permission issues.`n`nFIX:`n1. Check Application Event Log for details.`n2. Ensure target framework version is installed.`n3. Verify Azure Key Vault access policies." }
    "3"  = @{ Title = "500.31 - Failed to Find Native Dependencies"; Content = "CAUSE: Runtime not installed (e.g. targeting .NET Core 3.1 but it's not present).`n`nFIX:`n1. Run 'dotnet --info' to see installed runtimes.`n2. Install the required Hosting Bundle or Runtime." }
    "4"  = @{ Title = "500.32 - Failed to Load DLL"; Content = "CAUSE: ID architecture mismatch (32-bit vs 64-bit).`n`nFIX:`n1. Check IIS App Pool 'Enable 32-Bit Applications' setting.`n2. Republish app for matching architecture." }
    "5"  = @{ Title = "500.33 - Request Handler Load Failure"; Content = "CAUSE: App doesn't reference Microsoft.AspNetCore.App but tries to use ANCM.`n`nFIX: Ensure .runtimeconfig.json references Microsoft.AspNetCore.App." }
    "6"  = @{ Title = "500.34/35 - Mixed/Multiple Apps"; Content = "CAUSE: Running multiple in-process apps or mixed hosting models in the same process.`n`nFIX: Run apps in separate IIS Application Pools." }
    "7"  = @{ Title = "500.36 - Out-Of-Process Handler Load Failure"; Content = "CAUSE: Corrupted ANCM installation.`n`nFIX: Repair the .NET Hosting Bundle." }
    "8"  = @{ Title = "500.37 - Startup Time Limit Exceeded"; Content = "CAUSE: App took >120s to start.`n`nFIX:`n1. Check for CPU/Memory spikes.`n2. Increase startupTimeLimit in web.config." }
    "9"  = @{ Title = "500.38 - App DLL Not Found"; Content = "CAUSE: Single-file executable usage with In-Process hosting (unsupported).`n`nFIX:`n1. Set PublishSingleFile=false.`n2. OR Switch to OutOfProcess hosting model." }
    "10" = @{ Title = "502.5 - Process Failure"; Content = "CAUSE: Worker process failed to start (Common).`n`nFIX:`n1. Check Event Log/Stdout log.`n2. Verify installed Shared Frameworks.`n3. Check for app exceptions during Main()." }
    "11" = @{ Title = "0x800700c1 - Bad Image Format"; Content = "CAUSE: Bitness mismatch (trying to load 32-bit dll in 64-bit process or vice versa).`n`nFIX: Toggle 'Enable 32-Bit Applications' in IIS App Pool." }
    "12" = @{ Title = "0x800701b1 - Service Failed to Load"; Content = "CAUSE: Windows 'null' service disabled.`n`nFIX: Run 'sc.exe start null' in Admin Command Prompt." }
}

# --- Main Loop ---
if ([System.Environment]::OSVersion.Platform -eq "Unix") {
    Write-Warning "This script is designed for Windows/IIS troubleshooting. Some features may not work."
}

do {
    Show-Menu
    $choice = Read-Host "Select Option"
    
    switch ($choice.ToUpper()) {
        "Q" { Write-Host "Exiting..."; break }
        "S" { Open-Search }
        "C" { Run-SystemChecks }
        default {
            if ($kb.ContainsKey($choice)) {
                Show-Solution -Title $kb[$choice].Title -Content $kb[$choice].Content
            }
            else {
                Write-Host "Invalid Selection." -ForegroundColor Red
                Start-Sleep -Seconds 1
            }
        }
    }
} until ($choice.ToUpper() -eq "Q")
