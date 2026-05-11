## GitHub Actions

# You can extend this project by adding a GitHub Actions workflow
# that runs the provisioning script automatically on a schedule
# or when a new CSV is pushed to the repository.
#
# Example trigger: run every Monday at 9am to sync new hires
# 
# For now, run the script manually using:
#
#   .\Invoke-EntraProvisioning.ps1 `
#       -TenantId "your-tenant-id" `
#       -ClientId "your-client-id" `
#       -ClientSecret "your-secret" `
#       -CsvPath ".\users.csv"
