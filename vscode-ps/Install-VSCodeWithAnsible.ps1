<#
.SYNOPSIS
    Installs Visual Studio Code and the Red Hat Ansible extension.

.DESCRIPTION
    This script automates the installation of Visual Studio Code using winget
    and then installs the Red Hat Ansible extension using the VS Code CLI.

.PARAMETER SkipVSCodeInstall
    Skip VS Code installation if it's already installed.

.EXAMPLE
    .\Install-VSCodeWithAnsible.ps1
    Installs VS Code and the Ansible extension.

.EXAMPLE
    .\Install-VSCodeWithAnsible.ps1 -SkipVSCodeInstall
    Only installs the Ansible extension (assumes VS Code is already installed).

.NOTES
    Author: Bob
    Date: 2026-02-18
    Requires: Windows 10/11 with winget package manager
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$false)]
    [switch]$SkipVSCodeInstall
)

# Set error action preference
$ErrorActionPreference = "Stop"

# Function to write colored output
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

# Function to check if running as administrator
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Function to check if winget is available
function Test-WingetAvailable {
    try {
        $null = Get-Command winget -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

# Function to check if VS Code is installed
function Test-VSCodeInstalled {
    try {
        $null = Get-Command code -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

# Main script execution
try {
    Write-ColorOutput "`n=== Visual Studio Code and Ansible Extension Installer ===" "Cyan"
    Write-ColorOutput "Starting installation process...`n" "Cyan"

    # Check if running as administrator
    if (-not (Test-Administrator)) {
        Write-ColorOutput "WARNING: Not running as administrator. Some operations may fail." "Yellow"
        Write-ColorOutput "Consider running this script as administrator for best results.`n" "Yellow"
    }

    # Check if winget is available
    if (-not (Test-WingetAvailable)) {
        Write-ColorOutput "ERROR: winget is not available on this system." "Red"
        Write-ColorOutput "Please install the App Installer from the Microsoft Store or update Windows." "Red"
        exit 1
    }

    # Install Visual Studio Code
    if (-not $SkipVSCodeInstall) {
        Write-ColorOutput "Step 1: Installing Visual Studio Code..." "Green"
        
        if (Test-VSCodeInstalled) {
            Write-ColorOutput "Visual Studio Code is already installed." "Yellow"
            $response = Read-Host "Do you want to reinstall/update it? (Y/N)"
            if ($response -ne 'Y' -and $response -ne 'y') {
                Write-ColorOutput "Skipping VS Code installation.`n" "Yellow"
            }
            else {
                Write-ColorOutput "Updating Visual Studio Code..." "Green"
                winget install --id Microsoft.VisualStudioCode --silent --accept-package-agreements --accept-source-agreements
                Write-ColorOutput "Visual Studio Code updated successfully.`n" "Green"
            }
        }
        else {
            Write-ColorOutput "Installing Visual Studio Code via winget..." "Green"
            winget install --id Microsoft.VisualStudioCode --silent --accept-package-agreements --accept-source-agreements
            
            if ($LASTEXITCODE -eq 0) {
                Write-ColorOutput "Visual Studio Code installed successfully.`n" "Green"
            }
            else {
                throw "Failed to install Visual Studio Code. Exit code: $LASTEXITCODE"
            }
        }

        # Refresh environment variables to pick up the 'code' command
        Write-ColorOutput "Refreshing environment variables..." "Green"
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
        
        # Wait a moment for installation to complete
        Start-Sleep -Seconds 3
    }
    else {
        Write-ColorOutput "Step 1: Skipping VS Code installation (as requested).`n" "Yellow"
    }

    # Verify VS Code is available
    Write-ColorOutput "Step 2: Verifying VS Code installation..." "Green"
    if (-not (Test-VSCodeInstalled)) {
        Write-ColorOutput "ERROR: VS Code 'code' command not found in PATH." "Red"
        Write-ColorOutput "You may need to:" "Yellow"
        Write-ColorOutput "  1. Restart your PowerShell session" "Yellow"
        Write-ColorOutput "  2. Log out and log back in" "Yellow"
        Write-ColorOutput "  3. Manually add VS Code to your PATH" "Yellow"
        Write-ColorOutput "`nThen run this script again with -SkipVSCodeInstall parameter.`n" "Yellow"
        exit 1
    }
    Write-ColorOutput "VS Code is available in PATH.`n" "Green"

    # Install Red Hat Ansible extension
    Write-ColorOutput "Step 3: Installing Red Hat Ansible extension..." "Green"
    
    $extensionId = "redhat.ansible"
    
    # Check if extension is already installed
    $installedExtensions = code --list-extensions
    if ($installedExtensions -contains $extensionId) {
        Write-ColorOutput "Red Hat Ansible extension is already installed." "Yellow"
        $response = Read-Host "Do you want to reinstall/update it? (Y/N)"
        if ($response -ne 'Y' -and $response -ne 'y') {
            Write-ColorOutput "Skipping extension installation.`n" "Yellow"
        }
        else {
            Write-ColorOutput "Reinstalling Red Hat Ansible extension..." "Green"
            code --install-extension $extensionId --force
            Write-ColorOutput "Red Hat Ansible extension reinstalled successfully.`n" "Green"
        }
    }
    else {
        Write-ColorOutput "Installing extension: $extensionId" "Green"
        code --install-extension $extensionId
        
        if ($LASTEXITCODE -eq 0) {
            Write-ColorOutput "Red Hat Ansible extension installed successfully.`n" "Green"
        }
        else {
            throw "Failed to install Red Hat Ansible extension. Exit code: $LASTEXITCODE"
        }
    }

    # Display installed extensions
    Write-ColorOutput "Step 4: Verifying installation..." "Green"
    $installedExtensions = code --list-extensions
    if ($installedExtensions -contains $extensionId) {
        Write-ColorOutput "✓ Red Hat Ansible extension is installed and ready to use.`n" "Green"
    }
    else {
        Write-ColorOutput "WARNING: Extension installation completed but verification failed." "Yellow"
    }

    # Success message
    Write-ColorOutput "=== Installation Complete ===" "Cyan"
    Write-ColorOutput "Visual Studio Code and Red Hat Ansible extension are ready to use!" "Green"
    Write-ColorOutput "`nYou can now:" "White"
    Write-ColorOutput "  • Open VS Code by typing 'code' in the terminal" "White"
    Write-ColorOutput "  • Create and edit Ansible playbooks with syntax highlighting" "White"
    Write-ColorOutput "  • Use Ansible language features and IntelliSense`n" "White"

}
catch {
    Write-ColorOutput "`nERROR: An error occurred during installation:" "Red"
    Write-ColorOutput $_.Exception.Message "Red"
    Write-ColorOutput "`nStack Trace:" "Red"
    Write-ColorOutput $_.ScriptStackTrace "Red"
    exit 1
}