#!/bin/bash

# ------------------------------------------------------------------
#        Input Variable processing
# ------------------------------------------------------------------

echo Variables from reservation:
cat ./post_deploy_variables.json

post_deploy_variables="post_deploy_variables.json"
test_user_exit_key1=$(jq -r '.variables.test_user_exit_key2' "$post_deploy_variables")
test_user_exit_key2=$(jq -r '.variables.test_user_exit_key2' "$post_deploy_variables")
echo test_user_exit_key1: ${test_user_exit_key1}
echo test_user_exit_key2: ${test_user_exit_key2}


echo '{"greeting": "hello world"}' | jq > output.json

output_json="output.json"
greeting=$(jq -r '.greeting' "$output_json")

echo ${greeting}  

cat > ./post_deploy_text_output.txt <<EOF
<style> .additionalInstructions { font-family: Arial, sans-serif; margin: 20px; } .additionalInstructions h4 { font-size: 1.2em; font-weight: normal; background-color: #002d9c; border: 1px solid #b6dfc5; padding: 10px; border-radius: 5px; color: #dde1e6; } .additionalInstructions .bold { font-weight: bold; color: #ffffff; } .additionalInstructions table { width: 100%; border-collapse: collapse; margin-top: 15px; } .additionalInstructions td { border: 1px solid #cce3d0; padding: 12px; font-size: 0.95em; background-color: #d0e2ff; } .additionalInstructions tr:nth-child(even) td { background-color: #f1f9f4; } </style> <div class="additionalInstructions" id="additionalInstructions"> <h4><span class="bold">**Techzone Samples**"</span></h4> <table> <tbody><tr><td colspan="100%"><div> <h2>Instance URL</h2> <ul> <li>${greeting}</li> </ul></td></tr> <tr><td colspan="100%"><div> <h2>Username</h2></td></tr></tbody></table> </div>
EOF

# ------------------------------------------------------------------
#        Security Patch
# ------------------------------------------------------------------

echo 'root:${random_string.password.result}' | chpasswd
echo 'itzuser:${random_string.password.result}' | chpasswd
source /etc/os-release
case $ID in
  "rhel")
    dnf -y update openssh-server
    ;;
  "sles")
    zypper update -y openssh-server
    ;;
  "ubuntu")
    apt update
    DEBIAN_FRONTEND=noninteractive apt-get -y install openssh-server
    ;;
esac
semanage port -a -t ssh_port_t -p tcp ${var.ssh_port}      
sed -i '5iPort ${var.ssh_port}' /etc/ssh/sshd_config
sed -i '6iPermitRootLogin no' /etc/ssh/sshd_config
sed -i '7iPasswordAuthentication no' /etc/ssh/sshd_config
echo $VERSION_ID | grep -Eq "9.0|9.1|9.2|9.3"
if [[ $? == 0 ]] ; then
  sed -i '8iLoginGraceTime 0' /etc/ssh/sshd_config
  cat > /usr/local/libexec/close_non_finished_ssh_connections.sh <<EOF
#!/bin/sh
TIMEOUT=\$${1:-120}
export LANG=C

PIDS=()

for pid in \$(pgrep -x sshd); do
  if [[ \$(readlink -f /proc/\$pid/exe) == /usr/sbin/sshd ]] && \\
     tr -d '\0' < /proc/\$pid/cmdline 2>/dev/null | grep -Eq "^sshd: (\[accepted\]|unknown)"; then
      PIDS+=( \$pid )
  fi
done

now=\$(date +%s)
up_to_epoch=\$((\$now - \$TIMEOUT))

for pid in \$PIDS; do
  last_access=\$(stat -c %Y /proc/\$pid 2>/dev/null)
  if [ \$${last_access:-\$now} -lt \$up_to_epoch ]; then
      kill \$pid 2>/dev/null
  fi
done
EOF
  chmod +x /usr/local/libexec/close_non_finished_ssh_connections.sh
  restorecon -Fv /usr/local/libexec/close_non_finished_ssh_connections.sh
  cat > /etc/cron.d/close_non_finished_ssh_connections <<EOF
*/2 * * * * root /usr/local/libexec/close_non_finished_ssh_connections.sh
EOF
fi
systemctl restart sshd


# ------------------------------------------------------------------
#        Setup of instructlab in RHEL 
# ------------------------------------------------------------------

set -x 

# Core install
sudo dnf install -y g++ gcc make pip python3.11 python3.11-devel git

pip install --upgrade pip

# create directory if it doesn't exist
mkdir -p instructlab
cd instructlab

# Create python virtual env
python3.11 -m venv --upgrade-deps venv
source venv/bin/activate

# Remove package from the cache
pip cache remove llama_cpp_python

pip install GitPython

# GPU all arch
pip install instructlab -C cmake.args="-DLLAMA_CUBLAS=on -DCMAKE_CUDA_ARCHITECTURES=all-major"

# vllm
# pip install vllm@git+https://github.com/opendatahub-io/vllm@2024.08.01

# no GPU
# pip install git+https://github.com/instructlab/instructlab.git@${var.ilab_version} --extra-index-url=https://download.pytorch.org/whl/cpu

#serve up the model
ilab config init --non-interactive
ilab model download --repository instructlab/granite-7b-lab-GGUF --filename granite-7b-lab-Q4_K_M.gguf
ilab model download --repository instructlab/merlinite-7b-lab-GGUF --filename merlinite-7b-lab-Q4_K_M.gguf

# ------------------------------------------------------------------
#        Setup of flows <DISABLED>
# ------------------------------------------------------------------


# CURRENTLY DISABLED - need to pull flows from repo directly
# pip install wxflows_cli-1.0.0rc192-py3-none-any.whl --force-reinstall
