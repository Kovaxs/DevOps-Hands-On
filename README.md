# DevOps Pipeline Tutorial: Terraform + Ansible + Kubernetes

[![IaC](https://img.shields.io/badge/Infrastructure_as_Code-Ansible_|_Terraform-blue)](#)
[![Orchestration](https://img.shields.io/badge/Orchestration-Kubernetes-brightgreen)](#)

A hands-on tutorial repository that demonstrates how to build a complete infrastructure pipeline using **Ansible**, **Terraform**, and **Kubernetes** together. The project provisions a Proxmox-hosted VM cluster, bootstraps a K3s Kubernetes cluster onto it, and deploys a self-hosted GitLab instance — all from code.

> **Purpose:** Learning by doing. Each folder contains real, working code that shows how these three DevOps tools fit together in a practical workflow.

---

## What This Repo Teaches

| Tool           | What It Does Here                                                          | Folder                       |
| -------------- | -------------------------------------------------------------------------- | ---------------------------- |
| **Ansible**    | Creates a golden VM template on Proxmox VE and bootstraps K3s across nodes | [`ansible/`](ansible/)       |
| **Terraform**  | Declaratively provisions 3 VMs from the template (infrastructure as code)  | [`terraform/`](terraform/)   |
| **Kubernetes** | Manages the K3s cluster and deploys GitLab via Helm                        | [`kubernetes/`](kubernetes/) |

---

## Architecture

```text
┌─────────────────────────────────────────────────────────┐
│  1. ANSIBLE ──▶ Creates Ubuntu 26.04 VM template        │
│                    on Proxmox VE (golden image)         │
│                    + Bootstrap K3s cluster on the VMs   │
└───────────────────────────┬─────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────┐
│  2. TERRAFORM ──▶ Clones the template into 3 VMs        │
│                    (CPU, RAM, disk, network via IaC)    │
│                    Uses cloud-init for initial setup    │
└───────────────────────────┬─────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────┐
│  3. KUBERNETES ──▶ K3s cluster runs on the 3 nodes      │
│                    Helm deploys GitLab into the cluster │
└─────────────────────────────────────────────────────────┘
```

---

## Repository Structure

```text
.
├── ansible/
│   ├── ansible.cfg                # Ansible configuration
│   ├── hosts.ini                  # Inventory (Proxmox host + K3s nodes)
│   ├── create_template.yml        # Builds the Proxmox VM template
│   ├── create_template_v2.yml     # Alternative template playbook
│   └── deploy_k3s.yml             # Installs & configures K3s on all nodes
├── terraform/
│   ├── provider.tf                # Proxmox provider (bpg/proxmox)
│   ├── variables.tf               # Input variable definitions
│   ├── main.tf                    # VM provisioning (3 nodes, cloud-init)
│   ├── user_data.yml              # Cloud-init config (SSH, packages, users)
│   └── tfvars.secret             # Proxmox credentials (git-ignored)
├── kubernetes/
│   ├── cluster-config.yaml        # Local kubeconfig for cluster access
│   ├── gitlab-values.yaml         # Helm values for GitLab deployment
│   ├── .env.sh                    # Helper to export KUBECONFIG
│   └── README.md                  # Cluster management instructions
└── README.md
```

---

## Prerequisites

| Component      | Requirement                                             |
| -------------- | ------------------------------------------------------- |
| **Proxmox VE** | 8.x+ with API access enabled                            |
| **Ansible**    | 9.x+ with `community.proxmox` collection                |
| **Terraform**  | 1.9+                                                    |
| **Helm**       | 3.x+ (for GitLab deployment)                            |
| **kubectl**    | Latest stable (for cluster interaction)                 |
| **SSH key**    | Key pair for VM access (`~/.ssh/id_ed25519` or similar) |

Install the required Ansible collection:

```bash
ansible-galaxy collection install community.proxmox
```

---

## Quick Start — Step by Step

### Step 1: Build the Golden Image with Ansible

Create a reusable VM template on Proxmox by downloading Ubuntu 26.04 LTS and configuring it:

```bash
cd ansible
# Edit hosts.ini with your Proxmox IP and credentials
ansible-playbook -i hosts.ini create_template.yml
```

This downloads the Ubuntu ISO to Proxmox, creates a VM shell, and guides you through the manual installation steps. Once the VM is installed, you convert it to a template (`qm template 9004`).

### Step 2: Provision VMs with Terraform

Clone the template into 3 identical VMs that will become your Kubernetes nodes:

```bash
cd terraform
# Fill in your Proxmox credentials in tfvars.secret
cp tfvars.example tfvars.secret   # (template not included — create manually)

terraform init
terraform plan
terraform apply
```

Terraform creates:

- `ubuntu-node-1` — VM ID 806 (2 vCPU, 8 GB RAM)
- `ubuntu-node-2` — VM ID 807 (2 vCPU, 8 GB RAM)
- `ubuntu-node-3` — VM ID 808 (2 vCPU, 8 GB RAM)

Each VM is injected with cloud-init config (SSH keys, user accounts, QEMU Guest Agent).

**Required `tfvars.secret` content:**

```hcl
pve_api_url      = "https://<your-proxmox-ip>:8006/"
pve_api_password = "<your-password>"
ssh_public_key   = "<your-ssh-public-key>"
```

### Step 3: Bootstrap K3s with Ansible

Install and configure K3s across all three VMs:

```bash
cd ansible
# Edit hosts.ini — add the 3 VM IPs under [k3s_nodes]
ansible-playbook -i hosts.ini deploy_k3s.yml
```

This sets up a 3-node K3s cluster with embedded etcd, consisting of:

- 1 primary master node (cluster-init)
- 2 additional master nodes (HA control plane)

Verify the cluster:

```bash
kubectl get nodes
```

### Step 4: Deploy GitLab on Kubernetes

Deploy a self-hosted GitLab instance into the cluster:

```bash
# See kubernetes/README.md for full instructions
kubectl create namespace gitlab

helm repo add gitlab https://charts.gitlab.io/
helm upgrade --install gitlab gitlab/gitlab \
  -n gitlab \
  -f kubernetes/gitlab-values.yaml \
  --version "9.11.4" \
  --timeout 600s

# Get the initial root password
kubectl get secret gitlab-gitlab-initial-root-password -n gitlab \
  -o jsonpath="{.data.password}" | base64 --decode; echo
```

---

## Key Concepts Demonstrated

### Infrastructure as Code (Terraform)

- Declarative resource definitions using HCL
- Provider configuration and version locking
- Cloud-init integration for first-boot provisioning
- State management and idempotent applies

### Configuration Management (Ansible)

- Agentless automation over SSH and APIs
- Playbook structure with targeted host groups
- Template/image baking workflows
- Multi-node cluster bootstrapping

### Container Orchestration (Kubernetes)

- K3s lightweight Kubernetes distribution
- Helm chart deployments
- Cluster access configuration (kubeconfig management)
- Namespace isolation and secret handling

---

## The Complete Flow

```text
  Proxmox VE (Hypervisor)
       │
       ├── Ansible: downloads ISO, creates VM, bakes template
       │
       ├── Terraform: clones template → 3 VMs (IaC)
       │
       ├── Ansible: SSH into VMs, installs K3s → cluster
       │
       └── Kubernetes: Helm deploys GitLab on cluster
```

Each layer builds on the previous one — Ansible prepares the ground, Terraform constructs the infrastructure, and Kubernetes runs the workloads. The entire pipeline is reproducible from scratch.

---

## Notes

- The `terraform/tfvars.secret` file is git-ignored — never commit credentials.
- The Proxmox provider requires API tokens or user/password authentication configured on your Proxmox host.
- K3s is used instead of full Kubernetes for resource efficiency on a home lab setup.
- The Ubuntu 26.04 LTS ISO is ~2.6 GB — ensure sufficient disk space on your Proxmox storage.

---

## License

[MIT](LICENSE)
