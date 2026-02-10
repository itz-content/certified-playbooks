#!/bin/bash

###############################################################################
# VS Code Server Installation Script for RHEL/Fedora/CentOS
# 
# This script installs Visual Studio Code on RHEL, Fedora, or CentOS based
# distributions using the official Microsoft yum repository.
#
# Based on: https://code.visualstudio.com/docs/setup/linux
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run with sudo or as root"
        exit 1
    fi
}

check_distro() {
    if ! grep -qi "rhel\|fedora\|centos" /etc/os-release; then
        log_warn "This script is designed for RHEL, Fedora, or CentOS based distributions"
        log_warn "Continuing anyway, but some steps may not work..."
    fi
}

detect_package_manager() {
    if command -v dnf &> /dev/null; then
        PKG_MANAGER="dnf"
        log_info "Using dnf as package manager"
    elif command -v yum &> /dev/null; then
        PKG_MANAGER="yum"
        log_info "Using yum as package manager"
    else
        log_error "Neither dnf nor yum found. Please install a compatible package manager."
        exit 1
    fi
}

install_key_and_repo() {
    log_info "Importing Microsoft GPG key and adding VS Code repository..."
    
    rpm --import https://packages.microsoft.com/keys/microsoft.asc
    
    echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\nautorefresh=1\ntype=rpm-md\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" | tee /etc/yum.repos.d/vscode.repo > /dev/null
    
    if [ $? -eq 0 ]; then
        log_info "GPG key and repository configured successfully"
    else
        log_error "Failed to configure GPG key and repository"
        exit 1
    fi
}

update_cache() {
    log_info "Updating package cache..."
    
    if [ "$PKG_MANAGER" = "dnf" ]; then
        dnf check-update || true
    else
        yum check-update || true
    fi
}

install_vscode() {
    local package="${1:-code}"
    log_info "Installing VS Code ($package)..."
    
    if [ "$PKG_MANAGER" = "dnf" ]; then
        sudo dnf install -y "$package"
    else
        sudo yum install -y "$package"
    fi
    
    if [ $? -eq 0 ]; then
        log_info "VS Code installed successfully"
    else
        log_error "Failed to install VS Code"
        exit 1
    fi
}

verify_installation() {
    log_info "Verifying installation..."
    
    if command -v code &> /dev/null; then
        version=$(code --version | head -n 1)
        log_info "VS Code version: $version"
    else
        log_error "VS Code command not found after installation"
        exit 1
    fi
}

install_code_server() {
    log_info "Installing code-server for remote access..."
    
    # Install node 22

    dnf module enable -y nodejs:22
    sudo dnf install -y nodejs npm

    # Install code-server globally
    sudo npm install -g code-server --unsafe-perm =true --allow-root
    
    if [ $? -eq 0 ]; then
        log_info "code-server installed successfully"
    else
        log_error "Failed to install code-server"
        exit 1
    fi

    sudo firewall-cmd --zone=public --add-port=8080/tcp --permanent
    sudo firewall-cmd --reload

}

setup_code_server_service() {
    log_info "Setting up code-server as a systemd service..."
    
    local service_user="${1:-root}"
    local service_file="/etc/systemd/system/code-server.service"
    
    # Generate self-signed certificate
    local cert_info=$(generate_self_signed_cert)
    local cert_file=$(echo "$cert_info" | cut -d: -f1)
    local key_file=$(echo "$cert_info" | cut -d: -f2)
    
    # Create systemd service file with HTTPS configuration
    cat > "$service_file" << EOF
[Unit]
Description=Code Server
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/root
ExecStart=/usr/local/bin/code-server --bind-addr 0.0.0.0:8080 --cert=$cert_file --cert-key=$key_file
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

    if [ $? -eq 0 ]; then
        log_info "Service file created at $service_file"
        
        # Reload systemd daemon
        systemctl daemon-reload
        
        # Enable the service to start on boot
        systemctl enable code-server.service
        
        log_info "code-server service enabled to start on boot"
    else
        log_error "Failed to create service file"
        exit 1
    fi
}

start_code_server() {
    log_info "Starting code-server service..."
    
    systemctl start code-server.service
    
    if [ $? -eq 0 ]; then
        log_info "code-server started successfully"
        sleep 2
        
        # Check if service is running
        if systemctl is-active --quiet code-server.service; then
            log_info "code-server is running on https://localhost:8080"
            log_warn "Warning: Using self-signed certificate. You may need to accept the SSL warning in your browser."
            log_info "Check logs with: journalctl -u code-server -f"
        else
            log_warn "code-server service started but may not be running properly"
        fi
    else
        log_error "Failed to start code-server service"
        exit 1
    fi
}

generate_self_signed_cert() {
    log_info "Generating self-signed certificate for HTTPS..."
    
    local cert_dir="/root/.code-server-certs"
    local cert_file="$cert_dir/server.crt"
    local key_file="$cert_dir/server.key"
    
    # Create certificate directory
    mkdir -p "$cert_dir"
    chmod 700 "$cert_dir"
    
    # Check if certificate already exists
    if [ -f "$cert_file" ] && [ -f "$key_file" ]; then
        log_info "Self-signed certificate already exists at $cert_file"
        echo "$cert_file:$key_file"
        return 0
    fi
    
    # Generate self-signed certificate (valid for 365 days)
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout "$key_file" \
        -out "$cert_file" \
        -subj "/C=US/ST=State/L=City/O=Organization/CN=localhost"
    
    if [ $? -eq 0 ]; then
        chmod 600 "$key_file"
        chmod 644 "$cert_file"
        log_info "Self-signed certificate created successfully"
        log_info "Certificate: $cert_file"
        log_info "Key: $key_file"
        echo "$cert_file:$key_file"
    else
        log_error "Failed to generate self-signed certificate"
        exit 1
    fi
}

get_code_server_password() {
    log_info "Retrieving code-server access information..."
    
    # Check config file for password
    local config_dir="$HOME/.config/code-server"
    local config_file="$config_dir/config.yaml"
    
    if [ -f "$config_file" ]; then
        log_info "code-server config file: $config_file"
        log_info "Password can be found in config file or logs"
        log_info "View recent logs: journalctl -u code-server -n 20"
    fi
}

main() {
    log_info "Starting VS Code installation for RHEL/Fedora/CentOS"
    
    check_root
    check_distro
    detect_package_manager
    install_key_and_repo
    update_cache
    
   
    install_vscode "code"

    
    verify_installation
    
    # Install and start code-server for remote access

    install_code_server
    setup_code_server_service
    start_code_server
    get_code_server_password

    log_info "VS Code installation completed successfully!"
    log_info "You can start VS Code by running: code"
}

# Run main function
main
