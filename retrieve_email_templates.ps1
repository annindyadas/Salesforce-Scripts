# PowerShell script to retrieve all EmailTemplates from DEV sandbox
# Save as retrieve_email_templates.ps1 and run in your project root

$targetUsername = "DEV"  # Change to your sandbox alias if needed


$packageXmlPath = "package_temp.xml"
$tempFolderList = "temp_folders.txt"

# Remove old files
if (Test-Path $packageXmlPath) { Remove-Item $packageXmlPath }
if (Test-Path $tempFolderList) { Remove-Item $tempFolderList }

# Build XML content

$xmlContent = ""
$xmlContent += "<?xml version='1.0' encoding='utf-8' standalone='yes'?>`n"
$xmlContent += "<Package xmlns='http://soap.sforce.com/2006/04/metadata'>`n"
$xmlContent += "  <types>`n"

# Get all EmailFolders
$sfdxFolders = sfdx force:mdapi:listmetadata --metadatatype=EmailFolder --targetusername=$targetUsername --json | ConvertFrom-Json
if ($sfdxFolders.result) {
    $folders = $sfdxFolders.result | ForEach-Object { $_.fullName }
    $folders | Set-Content $tempFolderList
} else {
    Write-Host "No EmailFolders found."
    exit 1
}


# Show total folder count
$totalFolders = $folders.Count
Write-Host "Total Email Folders: $totalFolders"

# For each folder, get EmailTemplates and show index
for ($i = 0; $i -lt $totalFolders; $i++) {
    $folderName = $folders[$i]
    $displayIndex = $i + 1
    Write-Host "Processing folder ($displayIndex/$totalFolders): $folderName"
    $sfdxTemplates = sfdx force:mdapi:listmetadata --metadatatype=EmailTemplate --folder=$folderName --targetusername=$targetUsername --json | ConvertFrom-Json
    if ($sfdxTemplates.result) {
        foreach ($template in $sfdxTemplates.result) {
            $templateName = $template.fullName
            $xmlContent += "    <members>$templateName</members>`n"
        }
    }
}

$xmlContent += "    <name>EmailTemplate</name>`n"
$xmlContent += "  </types>`n"
$xmlContent += "  <version>65.0</version>`n"
$xmlContent += "</Package>`n"

# Write XML content to file
Set-Content -Path $packageXmlPath -Value $xmlContent

# Retrieve EmailTemplates
sfdx force:source:retrieve --targetusername=$targetUsername --manifest=$packageXmlPath

# Cleanup
Remove-Item $tempFolderList -ErrorAction SilentlyContinue
