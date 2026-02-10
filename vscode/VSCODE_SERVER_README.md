# Visual Studio Code Server Installation Playbook

## Overview
This Ansible playbook automates the installation of Visual Studio Code Server on Red Hat Enterprise Linux 9.6 VMs in TechZone environments.

## Prerequisites

- Red Hat Enterprise Linux 9.6
- Ansible 2.9 or higher
- Root or sudo access on target hosts
- Internet connectivity to download packages from Microsoft repositories

## Playbook: vscode-server-post-deploy.yml

### Features

1. **Version Verification**: Ensures the playbook runs only on Red Hat 9.x systems
2. **Repository Setup**: Configures Microsoft's official VS Code repository
3. **GPG Key Management**: Imports and validates Microsoft's GPG signing key
4. **Dependency Installation**: Installs required system libraries
5. **VS Code Installation**: Installs the latest stable version of Visual Studio Code
6. **Systemd Service**: Creates an optional systemd service for VS Code Server
7. **Installation Verification**: Validates successful installation and displays version info

### What Gets Installed

- Visual Studio Code (latest stable version)
- Required dependencies:
  - mesa-libGL
  - libXScrnSaver
  - libsecret
- Optional systemd service for VS Code Server

### Usage

#### Basic Installation

```bash
# Run the playbook on localhost
ansible-playbook vscode-server-post-deploy.yml

# Run on specific hosts
ansible-playbook -i inventory.yaml vscode-server-post-deploy.yml

# Run with verbose output
ansible-playbook vscode-server-post-deploy.yml -v
```

#### With Custom Inventory

```bash
# Create or update inventory.yaml with your target hosts
ansible-playbook -i custom_inventory.yaml vscode-server-post-deploy.yml
```

#### Using Ansible Vault for Credentials

```bash
# If you need to use sudo password
ansible-playbook vscode-server-post-deploy.yml --ask-become-pass

# Or with vault
ansible-playbook vscode-server-post-deploy.yml --ask-vault-pass
```

### Post-Installation

#### Starting VS Code Server Manually

```bash
# Start VS Code Server on port 8080 (accessible from any interface)
code serve-web --host 0.0.0.0 --port 8080

# Start with authentication token
code serve-web --host 0.0.0.0 --port 8080

# Start on localhost only
code serve-web --host 127.0.0.1 --port 8080
```

#### Using the Systemd Service

```bash
# Enable the service to start on boot
sudo systemctl enable code-server

# Start the service
sudo systemctl start code-server

# Check service status
sudo systemctl status code-server

# View service logs
sudo journalctl -u code-server -f
```

#### Accessing VS Code Server

Once running, access VS Code Server through your web browser:

```
http://<server-ip>:8080
```

For localhost access only:
```
http://localhost:8080
```

### Configuration Options

#### Customizing the Systemd Service

Edit `/etc/systemd/system/code-server.service` to customize:

- **Port**: Change `--port 8080` to your desired port
- **Host**: Change `--host 0.0.0.0` to restrict access
- **User**: Change the `User=` directive to run as a different user
- **Authentication**: Remove `--without-connection-token` to enable token authentication

After making changes:
```bash
sudo systemctl daemon-reload
sudo systemctl restart code-server
```

#### Firewall Configuration

If you need to access VS Code Server remotely, configure the firewall:

```bash
# Allow port 8080 through firewall
sudo firewall-cmd --permanent --add-port=8080/tcp
sudo firewall-cmd --reload

# Verify the rule
sudo firewall-cmd --list-ports
```

### Playbook Variables

You can customize these variables in the playbook or pass them via command line:

```yaml
vars:
  vscode_repo_key_url: "https://packages.microsoft.com/keys/microsoft.asc"
  vscode_repo_file: "/etc/yum.repos.d/vscode.repo"
```

Example with extra vars:
```bash
ansible-playbook vscode-server-post-deploy.yml \
  -e "vscode_repo_key_url=https://custom-mirror.com/microsoft.asc"
```

### Troubleshooting

#### Repository Issues

If you encounter repository errors:

```bash
# Clear yum cache
sudo dnf clean all

# Verify repository configuration
sudo dnf repolist

# Test repository access
sudo dnf info code
```

#### GPG Key Issues

If GPG key import fails:

```bash
# Manually import the key
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc

# Verify imported keys
rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SUMMARY}\n'
```

#### Service Issues

If the systemd service fails to start:

```bash
# Check service status
sudo systemctl status code-server

# View detailed logs
sudo journalctl -u code-server -n 50

# Check if port is already in use
sudo ss -tulpn | grep 8080
```

#### Permission Issues

If you encounter permission errors:

```bash
# Ensure the user has proper permissions
sudo chown -R $USER:$USER ~/.vscode-server

# Check SELinux status (if enabled)
sudo getenforce
sudo ausearch -m avc -ts recent
```

### Security Considerations

1. **Authentication**: By default, the systemd service runs without authentication. For production use, remove `--without-connection-token` to enable token-based authentication.

2. **Network Access**: The service binds to `0.0.0.0` (all interfaces). For security, consider:
   - Binding to `127.0.0.1` for localhost-only access
   - Using a reverse proxy (nginx/Apache) with SSL
   - Implementing firewall rules to restrict access

3. **User Context**: The service runs as the ansible user. Consider creating a dedicated service account.

4. **Updates**: Keep VS Code updated:
   ```bash
   sudo dnf update code
   ```

### Integration with TechZone

This playbook is designed to work as a post-deployment script in IBM TechZone:

1. Upload the playbook to your TechZone automation repository
2. Configure it as a post-deploy automation
3. The playbook will run automatically after VM provisioning

### Uninstallation

To remove VS Code:

```bash
# Stop and disable the service
sudo systemctl stop code-server
sudo systemctl disable code-server

# Remove the service file
sudo rm /etc/systemd/system/code-server.service
sudo systemctl daemon-reload

# Uninstall VS Code
sudo dnf remove code

# Remove repository configuration
sudo rm /etc/yum.repos.d/vscode.repo

# Remove user data (optional)
rm -rf ~/.vscode
rm -rf ~/.vscode-server
```

### Additional Resources

- [VS Code Documentation](https://code.visualstudio.com/docs)
- [VS Code Server Documentation](https://code.visualstudio.com/docs/remote/vscode-server)
- [VS Code Linux Setup](https://code.visualstudio.com/docs/setup/linux)
- [Ansible Documentation](https://docs.ansible.com/)

### Support

For issues specific to:
- **VS Code**: Visit [VS Code GitHub Issues](https://github.com/microsoft/vscode/issues)
- **TechZone**: Contact IBM TechZone support
- **This Playbook**: Review the troubleshooting section above

### License

This playbook is provided as-is for use with IBM TechZone environments.

### Version History

- **v1.0.0** (2026-02-03): Initial release
  - Red Hat 9.6 support
  - Automated repository setup
  - Systemd service configuration
  - Comprehensive error handling