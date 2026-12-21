# vm-images

Packer templates for building VM images on Proxmox. These templates produce reusable Proxmox VM templates that are later cloned by Terraform when provisioning new VMs.

Not to be confused with [`container-images/`](../container-images/), which holds Dockerfiles for container images.

## How it fits into the stack

```
vm-images/ (Packer)  →  infrastructure/ (Terraform)  →  configuration/ (Ansible)
Build VM template     Clone & provision VM        Configure & deploy services
```

Packer installs the OS, sets up cloud-init, and saves the result as a Proxmox template. Terraform then clones that template to create actual VMs — it never installs an OS itself.

## Available images

| Image | Proxmox template ID | Description |
|-------|---------------------|-------------|
| `ubuntu-server-24.04` | `999` | Ubuntu Server 24.04 LTS (Noble), cloud-init ready |

### What the template includes

- Ubuntu Server 24.04.1 LTS
- `qemu-guest-agent` — required for Proxmox VM management
- `cloud-init` configured for Proxmox (`99-pve.cfg`)
- SSH key authentication only (password auth disabled)
- `admin` user with passwordless sudo; authorized keys rendered at build time
  from `configuration/files/ssh-keys/`
- `admin` console password locked unless a hash is supplied at build time
- No swap

## Prerequisites

- Packer installed locally
- Ubuntu 24.04.1 ISO uploaded to Proxmox at `local:iso/ubuntu-24.04.1-live-server-amd64.iso`
- SSH key at `~/.ssh/id_rsa` (used during the build to connect to the VM).
  Its public half must be listed in `bootstrap_key_files` — see
  [SSH keys](#ssh-keys) below.
- Proxmox credentials and the image's console password hash, exported as
  environment variables. Copy the template and fill it in — the real file is
  gitignored:

```bash
cd ubuntu-server-24.04
cp proxmox-connection.sh.example proxmox-connection.sh
$EDITOR proxmox-connection.sh
source proxmox-connection.sh
```

## SSH keys

The image no longer hardcodes a public key. `ssh_authorized_keys` in the
cloud-init is rendered at build time from `configuration/files/ssh-keys/`,
selected by the `bootstrap_key_files` variable in `ubuntu-server.pkr.hcl`:

```hcl
variable "bootstrap_key_files" {
    default = ["dmitry-bootstrap.pub"]
}
```

That list is deliberately a subset — only the machines that must reach a VM
before Ansible first runs. Every other key is installed afterwards by the
`ssh-authorized-keys` Ansible role. See `configuration/README.md`.

**The key Packer authenticates with must be in that list.** Packer connects
using `ssh_private_key_file` (`~/.ssh/id_rsa`); if the matching public key is
not authorized in the rendered cloud-init, the build hangs until
`ssh_timeout` (30 minutes) and fails. Check before building:

```bash
ssh-keygen -lf ~/.ssh/id_rsa.pub
ssh-keygen -lf ../../configuration/files/ssh-keys/dmitry-bootstrap.pub
```

## Console password

The `admin` account's console password is supplied at build time and never
stored in the repository:

```bash
# generate a hash
mkpasswd --method=SHA-512 --rounds=500000

# then either
export PKR_VAR_admin_password_hash='$6$rounds=500000$...'
# or put it in credentials.pkrvars.hcl (gitignored) and build with
packer build -var-file=credentials.pkrvars.hcl .
```

Left unset, the image's `admin` account is locked (`lock_passwd: true`) and
reachable by SSH key only — which is how every machine here is managed.
Set it if you want console access via the Proxmox web UI, e.g. to recover a
VM whose network is broken.

Note the hash still travels to the VM over plain HTTP during the autoinstall,
as that is how cloud-init autoinstall works. This keeps the hash out of git;
it is not protection against a capture on the build network.

## Building an image

```bash
cd ubuntu-server-24.04

# Install required Packer plugins
packer init ubuntu-server.pkr.hcl

# Validate the template
packer validate ubuntu-server.pkr.hcl

# Build and publish to Proxmox
packer build ubuntu-server.pkr.hcl
```

The build takes roughly 10–15 minutes. On completion, the template appears in Proxmox under VM ID `999` and is ready to be cloned by Terraform.

## Adding a new image

Create a new subdirectory following the same structure:

```
vm-images/
└── <os-name-version>/
    ├── files/                         # files copied into the VM during build
    ├── http/                          # cloud-init autoinstall config served over HTTP
    │   ├── meta-data
    │   └── user-data.pkrtpl.hcl       # templated at build time (SSH keys, password hash)
    ├── proxmox-connection.sh.example  # copy to proxmox-connection.sh (gitignored)
    └── <name>.pkr.hcl
```
