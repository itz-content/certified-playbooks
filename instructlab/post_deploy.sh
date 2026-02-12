#!/bin/bash

# ------------------------------------------------------------------
#        Input Variable processing
# ------------------------------------------------------------------

echo Variables from reservation:
cat ./post_deploy_variables.json

post_deploy_variables="post_deploy_variables.json"
ilab_version=$(jq -r '.variables.ilab_version' "$post_deploy_variables")
ssh_port=2223
echo ilab_version: ${ilab_version}

# ------------------------------------------------------------------
#        Setup of instructlab in RHEL 
# ------------------------------------------------------------------

set -x 

# Core install
sudo dnf install -y g++ gcc make pip python3.11 python3.11-devel git

pip install --upgrade pip

# create directory if it doesn't exist
cd /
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
# pip install git+https://github.com/instructlab/instructlab.git@${ilab_version} --extra-index-url=https://download.pytorch.org/whl/cpu

#serve up the model
ILABCONFIG=`ilab config init --non-interactive`
ilab model download --repository instructlab/granite-7b-lab-GGUF --filename granite-7b-lab-Q4_K_M.gguf
ilab model download --repository instructlab/merlinite-7b-lab-GGUF --filename merlinite-7b-lab-Q4_K_M.gguf

cat > ~/post_deploy/post_deploy_text_output.txt <<EOF
<style> .additionalInstructions { font-family: Arial, sans-serif; margin: 20px; } .additionalInstructions h4 { font-size: 1.2em; font-weight: normal; background-color: #002d9c; border: 1px solid #b6dfc5; padding: 10px; border-radius: 5px; color: #dde1e6; } .additionalInstructions .bold { font-weight: bold; color: #ffffff; } .additionalInstructions table { width: 100%; border-collapse: collapse; margin-top: 15px; } .additionalInstructions td { border: 1px solid #cce3d0; padding: 12px; font-size: 0.95em; background-color: #d0e2ff; } .additionalInstructions tr:nth-child(even) td { background-color: #f1f9f4; } </style> <div class="additionalInstructions" id="additionalInstructions"> <h4><span class="bold">**Instructlab Opensource**"</span></h4> <table> <tbody><tr><td colspan="100%"><div> <h2>Configuration Output</h2> <ul> <li>${ILABCONFIG}</li> </ul></td></tr></tbody></table> </div>
EOF

# ------------------------------------------------------------------
#        Setup of flows <DISABLED>
# ------------------------------------------------------------------


# CURRENTLY DISABLED - need to pull flows from repo directly
# pip install wxflows_cli-1.0.0rc192-py3-none-any.whl --force-reinstall
