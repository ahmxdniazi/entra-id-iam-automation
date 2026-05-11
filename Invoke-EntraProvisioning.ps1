#Requires -Version 5.1
<#
.SYNOPSIS
    Microsoft Entra ID — Bulk User & Group Provisioning via Microsoft Graph API

.DESCRIPTION
    Automates the creation of Entra ID users and security groups from a CSV file.
    Authenticates using a registered Entra ID app (client credentials flow),
    provisions each user with department/job title metadata, dynamically creates
    groups if they don't exist, and assigns users to their respective groups.

.PARAMETER TenantId
    Your Entra ID (Azure AD) Tenant ID.

.PARAMETER ClientId
    Application (Client) ID of your registered Entra ID app.

.PARAMETER ClientSecret
    Client secret value of your registered Entra ID app.

.PARAMETER CsvPath
    Full path to the CSV file containing user data.

.EXAMPLE
    .\Invoke-EntraProvisioning.ps1 `
        -TenantId "your-tenant-id" `
        -ClientId "your-client-id" `
        -ClientSecret "your-secret" `
        -CsvPath ".\users.csv"

.NOTES
    Author      : Muhammad Ahmad
    Project     : Entra ID IAM Automation — Project 1
    Requires    : Microsoft Graph API permissions:
                    - User.ReadWrite.All (Application)
                    - Group.ReadWrite.All (Application)
                    - Directory.ReadWrite.All (Application)
    CSV Columns : DisplayName, UserPrincipalName, Department, JobTitle, Password, Groups
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory)]
    [string]$TenantId,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [Parameter(Mandatory)]
    [string]$ClientSecret,

    [Parameter(Mandatory)]
    [string]$CsvPath
)

# ─── FORCE TLS 1.2 ──────────────────────────────────────────────────────────
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# ─── HELPER: Write colored status messages ──────────────────────────────────
function Write-Status {
    param([string]$Message, [string]$Type = "Info")
    $colors = @{ Info = "Cyan"; Success = "Green"; Warning = "Yellow"; Error = "Red" }
    $prefix = @{ Info = "  ○"; Success = "  ✓"; Warning = "  ⚠"; Error = "  ✗" }
    Write-Host "$($prefix[$Type]) $Message" -ForegroundColor $colors[$Type]
}

# ─── STEP 1: AUTHENTICATE ───────────────────────────────────────────────────
Write-Host ""
Write-Host "══════════════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host "  Microsoft Entra ID — Bulk Provisioning Tool" -ForegroundColor White
Write-Host "══════════════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host ""
Write-Host "[ Step 1 ] Authenticating with Microsoft Graph API..." -ForegroundColor White

try {
    $tokenBody = @{
        Grant_type    = "client_credentials"
        Scope         = "https://graph.microsoft.com/.default"
        Client_id     = $ClientId
        Client_secret = $ClientSecret
    }
    $tokenResponse = Invoke-RestMethod `
        -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" `
        -Method POST -Body $tokenBody
    $headers = @{ Authorization = "Bearer $($tokenResponse.access_token)" }
    Write-Status "Token acquired successfully" "Success"
} catch {
    Write-Status "Authentication failed: $($_.Exception.Message)" "Error"
    exit 1
}

# ─── STEP 2: LOAD CSV ───────────────────────────────────────────────────────
Write-Host ""
Write-Host "[ Step 2 ] Loading user data from CSV..." -ForegroundColor White

if (-not (Test-Path $CsvPath)) {
    Write-Status "CSV file not found: $CsvPath" "Error"
    exit 1
}

$users = Import-Csv $CsvPath
Write-Status "Found $($users.Count) user(s) to provision" "Success"

# ─── STEP 3: PROVISION USERS ────────────────────────────────────────────────
Write-Host ""
Write-Host "[ Step 3 ] Provisioning users and groups..." -ForegroundColor White
Write-Host "──────────────────────────────────────────────────────" -ForegroundColor DarkGray

$successCount = 0
$failCount    = 0

foreach ($u in $users) {
    Write-Host ""
    Write-Host "  → $($u.DisplayName)" -ForegroundColor White

    try {
        # Create user
        $mailNickname = $u.UserPrincipalName.Split("@")[0]
        $userBody = @{
            accountEnabled    = $true
            displayName       = $u.DisplayName
            mailNickname      = $mailNickname
            userPrincipalName = $u.UserPrincipalName
            department        = $u.Department
            jobTitle          = $u.JobTitle
            passwordProfile   = @{
                forceChangePasswordNextSignIn = $true
                password = $u.Password
            }
        } | ConvertTo-Json

        $newUser = Invoke-RestMethod `
            -Uri "https://graph.microsoft.com/v1.0/users" `
            -Method POST -Headers $headers `
            -ContentType "application/json" -Body $userBody

        Write-Status "User created  [$($u.JobTitle) — $($u.Department)]" "Success"

        # Handle group assignment
        $groupNames = $u.Groups -split ","
        foreach ($groupName in $groupNames) {
            $groupName = $groupName.Trim()

            # Check if group exists
            $existing = Invoke-RestMethod `
                -Uri "https://graph.microsoft.com/v1.0/groups?`$filter=displayName eq '$groupName'" `
                -Method GET -Headers $headers

            if ($existing.value.Count -eq 0) {
                # Create group
                $groupBody = @{
                    displayName     = $groupName
                    mailEnabled     = $false
                    mailNickname    = ($groupName -replace "\s", "")
                    securityEnabled = $true
                } | ConvertTo-Json

                $group = Invoke-RestMethod `
                    -Uri "https://graph.microsoft.com/v1.0/groups" `
                    -Method POST -Headers $headers `
                    -ContentType "application/json" -Body $groupBody

                Write-Status "Group created: $groupName" "Warning"
            } else {
                $group = $existing.value[0]
                Write-Status "Group exists:  $groupName" "Info"
            }

            # Add user to group
            $memberBody = @{
                "@odata.id" = "https://graph.microsoft.com/v1.0/directoryObjects/$($newUser.id)"
            } | ConvertTo-Json

            Invoke-RestMethod `
                -Uri "https://graph.microsoft.com/v1.0/groups/$($group.id)/members/`$ref" `
                -Method POST -Headers $headers `
                -ContentType "application/json" -Body $memberBody

            Write-Status "Assigned to:   $groupName" "Success"
        }

        $successCount++

    } catch {
        Write-Status "FAILED: $($_.Exception.Message)" "Error"
        if ($_.ErrorDetails.Message) {
            Write-Status "Details: $($_.ErrorDetails.Message)" "Error"
        }
        $failCount++
    }
}

# ─── SUMMARY ────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "══════════════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host "  Provisioning Complete" -ForegroundColor White
Write-Host "══════════════════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host "  Succeeded : $successCount user(s)" -ForegroundColor Green
if ($failCount -gt 0) {
    Write-Host "  Failed    : $failCount user(s)" -ForegroundColor Red
}
Write-Host ""
Write-Host "  Verify in Azure Portal → Entra ID → Users & Groups" -ForegroundColor DarkGray
Write-Host ""
