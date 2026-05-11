# 🔐 Entra ID — Bulk User & Group Provisioning via Microsoft Graph API

> **Microsoft Entra ID · PowerShell · Graph API · IAM Automation**  
> Automate identity lifecycle management — provision users, create security groups, and assign memberships from a single CSV file.

---

## 📌 Project Overview

This project automates the creation and management of users and security groups in **Microsoft Entra ID (formerly Azure AD)** using **PowerShell** and the **Microsoft Graph API**.

Instead of manually creating users one-by-one in the Azure Portal, this tool reads a structured CSV file and:

- ✅ Bulk-creates users with department and job title metadata
- ✅ Dynamically creates security groups if they don't already exist
- ✅ Assigns each user to their designated group(s)
- ✅ Handles errors gracefully and reports a clear summary

This is **Project 1** of the [Microsoft Entra ID IAM Learning Roadmap](https://learn.microsoft.com/en-us/entra/identity/) — Beginner level.

---

## 🏗️ Architecture

```
CSV File (users.csv)
        │
        ▼
PowerShell Script (Invoke-EntraProvisioning.ps1)
        │
        ├── OAuth 2.0 Client Credentials Flow
        │         └── login.microsoftonline.com → Access Token
        │
        └── Microsoft Graph API (graph.microsoft.com)
                  ├── POST /v1.0/users          → Create Users
                  ├── GET  /v1.0/groups         → Check Group Exists
                  ├── POST /v1.0/groups         → Create Groups
                  └── POST /v1.0/groups/{id}/members/$ref → Assign Members
```

---

## 📋 Prerequisites

| Requirement | Details |
|-------------|---------|
| PowerShell | Version 5.1 or later |
| Entra ID Tenant | Free tier is sufficient |
| App Registration | With admin-consented Graph API permissions |
| Graph API Permissions | `User.ReadWrite.All`, `Group.ReadWrite.All`, `Directory.ReadWrite.All` (Application) |

---

## 🚀 Quick Start

### Step 1 — Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/entra-id-iam-automation.git
cd entra-id-iam-automation
```

### Step 2 — Configure your CSV

Edit `users.csv` and replace `YOURDOMAIN` with your actual Entra ID domain:

```csv
DisplayName,UserPrincipalName,Department,JobTitle,Password,Groups
John Doe,john.doe@YOURDOMAIN.onmicrosoft.com,IT,Cloud Engineer,TempPass123!,IT-Team
Jane Smith,jane.smith@YOURDOMAIN.onmicrosoft.com,HR,Manager,TempPass123!,HR-Team
Alex Chen,alex.chen@YOURDOMAIN.onmicrosoft.com,Finance,Analyst,TempPass123!,Finance-Team
```

> 💡 The `Groups` column supports a single group per user. Extend the script for multiple groups by comma-separating values.

### Step 3 — Run the script

```powershell
.\Invoke-EntraProvisioning.ps1 `
    -TenantId    "your-tenant-id" `
    -ClientId    "your-client-id" `
    -ClientSecret "your-client-secret" `
    -CsvPath     ".\users.csv"
```

---

## 📁 Project Structure

```
entra-id-iam-automation/
│
├── Invoke-EntraProvisioning.ps1   # Main automation script
├── users.csv                      # Sample user data (template)
├── README.md                      # This file
│
└── screenshots/                   # Step-by-step proof of work
    ├── 01_app_registration.png    # Entra ID App Registration setup
    ├── 02_app_created.png         # App credentials overview
    ├── 03_powershell_token_auth.png  # Token acquisition & auth
    ├── 04_all_users_created.png   # Users visible in Entra ID portal
    ├── 05_groups_created.png      # Security groups in Entra ID
    ├── 06_csv_verification.png    # CSV loaded & verified in PowerShell
    └── 07_bulk_provisioning_output.png  # Final provisioning output
```

---

## 📸 Screenshots — Step by Step

### 1. App Registration in Entra ID
![App Registration](screenshots/01_app_registration.png)
> Created a new App Registration in Microsoft Entra ID to allow programmatic access via the Graph API. Set supported account types to "This organization only" for security.

---

### 2. App Credentials Overview
![App Created](screenshots/02_app_created.png)
> The registered app `Entra-User-Provisioning-Tool` showing the Application (Client) ID, Directory (Tenant) ID, and confirmed client credentials (secret) in place.

---

### 3. PowerShell — Token Acquisition & Authentication
![PowerShell Auth](screenshots/03_powershell_token_auth.png)
> PowerShell script authenticating against Microsoft identity platform using the OAuth 2.0 client credentials flow. Token acquired and headers set for subsequent Graph API calls.

---

### 4. All Users Created in Entra ID
![All Users](screenshots/04_all_users_created.png)
> Azure Portal confirming all provisioned users — John Doe, Jane Smith, Alex Chen — visible in Entra ID alongside the tenant admin account. Users were created with department and job title metadata.

---

### 5. Security Groups Created
![Groups](screenshots/05_groups_created.png)
> Four security groups automatically created by the script: `IT-Team`, `HR-Team`, `Finance-Team`, and `AutomatedGroup`. All are Cloud-sourced, security-enabled, with Assigned membership type.

---

### 6. CSV Data Verified in PowerShell
![CSV Verification](screenshots/06_csv_verification.png)
> CSV file loaded and verified using `Import-Csv` and `Format-Table`. All columns (DisplayName, UPN, Department, JobTitle, Password, Groups) parsed correctly before provisioning.

---

### 7. Bulk Provisioning Output
![Provisioning Output](screenshots/07_bulk_provisioning_output.png)
> Final script output showing users and groups being processed. Each user created and assigned to their respective group with clear status messages.

---

## 🔧 How It Works

```
1. Authenticate   →  OAuth 2.0 client_credentials grant → access token
2. Load CSV       →  Import-Csv reads all user rows
3. For each user:
     a. POST /users         → create user with metadata
     b. GET  /groups        → check if group exists
     c. POST /groups        → create group if missing
     d. POST /members/$ref  → add user to group
4. Print summary  →  success/failure count
```

---

## ⚙️ Graph API Permissions Required

Go to **Azure Portal → App Registration → API Permissions** and add:

| Permission | Type | Purpose |
|------------|------|---------|
| `User.ReadWrite.All` | Application | Create and manage users |
| `Group.ReadWrite.All` | Application | Create and manage groups |
| `Directory.ReadWrite.All` | Application | Read directory objects |

> ⚠️ Click **"Grant admin consent"** after adding permissions — without this, all API calls return `403 Forbidden`.

---

## 🛡️ Security Notes

- Never commit your `ClientSecret` to source control
- Use **Azure Key Vault** in production to store secrets securely
- Rotate client secrets every 90 days
- Apply **least-privilege**: only grant the permissions your script actually needs
- This script uses **Application permissions** (daemon flow) — suitable for background automation

---

## 📈 Skills Demonstrated

- Microsoft Entra ID (Azure AD) administration
- App Registration and service principal configuration
- OAuth 2.0 client credentials authentication flow
- Microsoft Graph API (REST) — Users & Groups endpoints
- PowerShell scripting and automation
- CSV-driven bulk identity provisioning
- Error handling and logging in PowerShell
- Role-Based Access Control (RBAC) concepts
- Zero Trust identity principles

---

## 🗺️ What's Next — IAM Roadmap

| # | Project | Level | Status |
|---|---------|-------|--------|
| 1 | **User & Group Management Automation** | Beginner | ✅ Complete |
| 2 | Conditional Access Policy Lab | Beginner–Intermediate | 🔜 Next |
| 3 | App Registration & OAuth 2.0 SSO Integration | Intermediate | ⬜ Planned |
| 4 | Privileged Identity Management (PIM) Dashboard | Advanced | ⬜ Planned |
| 5 | Zero Trust Identity Governance Pipeline | Expert | ⬜ Planned |

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

## 👤 Author

**Muhammad Ahmad**  
Identity & Access Management | Microsoft Entra ID | Cloud Security  

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-0A66C2?style=flat&logo=linkedin)](https://linkedin.com/in/YOUR_LINKEDIN)
[![GitHub](https://img.shields.io/badge/GitHub-Follow-181717?style=flat&logo=github)](https://github.com/YOUR_USERNAME)

---

*Built as part of a hands-on Microsoft Entra ID IAM learning roadmap — from beginner to expert.*
