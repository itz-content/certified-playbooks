# Quick Start Guide - VS Code Server on TechZone

## 🚀 Quick Installation (5 minutes)

### Step 1: Clone or Download the Playbook

```bash
# If in a git repository
git clone <your-repo-url>
cd <repo-directory>

# Or download the files directly to your TechZone VM
```

### Step 2: Verify Prerequisites

```bash
# Check Red Hat version
cat /etc/redhat-release
# Should show: Red Hat Enterprise Linux release 9.x

# Check Ansible is installed
ansible --version
# If not installed: sudo dnf install -y ansible-core

# Verify internet connectivity
ping -c 3 packages.microsoft.com
```

### Step 3: Run the Playbook

```bash
# For local installation (simplest method)
ansible-playbook vscode-server-post-deploy.yml

# With verbose output to see what's happening
ansible-playbook vscode-server-post-deploy.yml -v
```

### Step 4: Start VS Code Server

```bash
# Option A: Start manually (for testing)
code serve-web --host 0.0.0.0 --port 8080

# Option B: Use systemd service (recommended for production)
sudo systemctl enable code-server
sudo systemctl start code-server
```

### Step 5: Access VS Code Server

Open your web browser and navigate to:
```
http://<your-vm-ip>:8080
```

To find your VM IP:
```bash
hostname -I | awk '{print $1}'
```

---

## 🔧 Common TechZone Scenarios

### Scenario 1: Single VM Installation (Most Common)

```bash
# Run on the current VM
ansible-playbook vscode-server-post-deploy.yml
```

### Scenario 2: Multiple VMs Installation

1. Create an inventory file with your VMs:

```yaml
# my-vms.yaml
all:
  hosts:
    vm1:
      ansible_host: 192.168.1.10
    vm2:
      ansible_host: 192.168.1.11
  vars:
    ansible_user: root
```

2. Run the playbook:

```bash
ansible-playbook -i my-vms.yaml vscode-server-post-deploy.yml
```

### Scenario 3: Post-Deploy Automation in TechZone

1. Upload `vscode-server-post-deploy.yml` to your TechZone automation repository
2. Configure as a post-deploy script in TechZone
3. The playbook runs automatically after VM provisioning

---

## 🔥 Troubleshooting Quick Fixes

### Issue: "Connection refused" when accessing VS Code Server

```bash
# Check if service is running
sudo systemctl status code-server

# Check if port is open
sudo ss -tulpn | grep 8080

# Open firewall port
sudo firewall-cmd --permanent --add-port=8080/tcp
sudo firewall-cmd --reload
```

### Issue: "Repository not found" error

```bash
# Clear cache and retry
sudo dnf clean all
ansible-playbook vscode-server-post-deploy.yml
```

### Issue: "Permission denied" errors

```bash
# Ensure you have sudo privileges
sudo -v

# Run playbook with become password
ansible-playbook vscode-server-post-deploy.yml --ask-become-pass
```

### Issue: Playbook fails on version check

```bash
# Check your RHEL version
cat /etc/redhat-release

# If you need to skip version check (not recommended)
# Edit the playbook and comment out the version verification task
```

---

## 📋 Verification Checklist

After installation, verify everything works:

- [ ] VS Code is installed: `code --version`
- [ ] Service is running: `sudo systemctl status code-server`
- [ ] Port is listening: `sudo ss -tulpn | grep 8080`
- [ ] Firewall allows traffic: `sudo firewall-cmd --list-ports`
- [ ] Can access web interface: Open browser to `http://<vm-ip>:8080`

---

## 🎯 Next Steps

1. **Customize Settings**: Configure VS Code extensions and settings
2. **Secure Access**: Set up authentication tokens or reverse proxy
3. **Install Extensions**: Add language support and tools you need
4. **Configure Workspace**: Set up your development environment

---

## 📚 Additional Resources

- Full documentation: See `VSCODE_SERVER_README.md`
- VS Code docs: https://code.visualstudio.com/docs
- TechZone support: Contact your TechZone administrator

---

## ⚡ One-Liner Installation

For experienced users who want the fastest installation:

```bash
ansible-playbook vscode-server-post-deploy.yml && sudo systemctl enable --now code-server && echo "VS Code Server running at http://$(hostname -I | awk '{print $1}'):8080"
```

---

## 🛡️ Security Notes for TechZone

- Default configuration allows access from any IP (0.0.0.0)
- No authentication token by default (for ease of use in demos)
- For production use, enable authentication and restrict network access
- Consider using TechZone's VPN or bastion host for secure access

---

## 💡 Tips for TechZone Users

1. **Save your work**: VS Code Server stores files on the VM, back up important work
2. **Resource usage**: VS Code Server is lightweight but monitor VM resources
3. **Extensions**: Install only needed extensions to keep performance optimal
4. **Updates**: Run `sudo dnf update code` periodically for security updates
5. **Cleanup**: Stop the service when not in use to save resources

---

## 🆘 Getting Help

If you encounter issues:

1. Check the troubleshooting section above
2. Review logs: `sudo journalctl -u code-server -n 50`
3. Consult full documentation: `VSCODE_SERVER_README.md`
4. Contact TechZone support with error messages and logs

---

**Installation Time**: ~5 minutes  
**Difficulty**: Beginner-friendly  
**Requirements**: RHEL 9.6, Internet access, sudo privileges