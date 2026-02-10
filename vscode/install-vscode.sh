#!/bin/bash

# VS Code Installation Script for Red Hat 9.7
# This script installs Visual Studio Code on IBM Cloud Red Hat 9.7 VPC VSI
# Based on official documentation: https://code.visualstudio.com/docs/setup/linux

set -e

echo "Installing Visual Studio Code on Red Hat 9.7..."

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root (use sudo)"
   exit 1
fi

# Update package manager
echo "Updating package manager..."
dnf clean all; dnf update -y

#Install the key and yum repository
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc &&
echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\nautorefresh=1\ntype=rpm-md\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" | sudo tee /etc/yum.repos.d/vscode.repo > /dev/null

# Import Microsoft's GPG key
echo "Importing Microsoft GPG key..."
rpm --import https://packages.microsoft.com/keys/microsoft.asc

# Add Microsoft repository
echo "Adding Microsoft repository..."
dnf install -y https://packages.microsoft.com/yum/ms-prod.repo

# Install VS Code
echo "Installing Visual Studio Code..."
dnf install -y code

# Verify installation
if command -v code &> /dev/null; then
    CODE_VERSION=$(code --version | head -n 1)
    echo "Successfully installed VS Code version: $CODE_VERSION"
else
    echo "Installation failed: VS Code command not found"
    exit 1
fi

# Install VS Code Server
echo "Installing VS Code Server..."
code serve-web --accept-server-license-terms

# Start VS Code Server in background
echo "Starting VS Code Server..."
nohup code serve-web --accept-server-license-terms > /var/log/vscode-server.log 2>&1 &

# Get the VS Code Server PID
VSCODE_PID=$!
echo "VS Code Server started with PID: $VSCODE_PID"

# Wait a moment for the server to start
sleep 3

# Display connection information
echo ""
echo "=========================================="
echo "Installation and Setup Complete!"
echo "=========================================="
echo "VS Code Server is running in the background"
echo "Log file: /var/log/vscode-server.log"
echo ""
echo "To access VS Code Server:"
echo "  - Open your browser and navigate to: http://<your-vsi-ip>:8000"
echo "  - Replace <your-vsi-ip> with your VSI's public or private IP address"
echo ""
echo "To check VS Code Server status:"
echo "  tail -f /var/log/vscode-server.log"
echo ""
echo "To stop VS Code Server:"
echo "  pkill -f 'code serve-web'"
echo "=========================================="
