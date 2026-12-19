# Ubuntu Server Noble (24.04.x)
# ---
# Packer Template to create an Ubuntu Server (Noble 24.04.x) on Proxmox

packer {
  required_plugins {
    proxmox = {
      version = "~> 1"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

variable "proxmox_username" {
    type    = string
    default = "root@pam"
}

variable "proxmox_node" {
    type    = string
    default = "proxmox-0"
}

# Public keys baked into the image, by filename in
# configuration/files/ssh-keys/. Only the machines that must reach a VM before
# Ansible first runs belong here; everything else is installed later by the
# ssh-authorized-keys role.
#
# The key matching ssh_private_key_file below MUST be in this list, or the
# build cannot connect and times out after ssh_timeout.
variable "bootstrap_key_files" {
    type    = list(string)
    default = ["dmitry-bootstrap.pub"]
}

# Console password hash for the admin user. Never commit a value here - supply
# it at build time, either way:
#
#   export PKR_VAR_admin_password_hash='$6$rounds=500000$...'
#   packer build -var-file=credentials.pkrvars.hcl .
#
# (credentials* is gitignored.) Generate with:
#
#   mkpasswd --method=SHA-512 --rounds=500000
#
# Left empty, the admin account is created with no password and locked -
# SSH key access still works, which is how every machine here is managed.
variable "admin_password_hash" {
    type      = string
    sensitive = true
    default   = ""
}

locals {
    ssh_keys_dir = "${path.root}/../../configuration/files/ssh-keys"
    # trimspace: a trailing newline inside a YAML list item yields an
    # authorized_keys entry that looks correct and does not work.
    bootstrap_keys = [
        for f in var.bootstrap_key_files : trimspace(file("${local.ssh_keys_dir}/${f}"))
    ]
}

# Resource Definiation for the VM Template
source "proxmox-iso" "ubuntu-server-noble" {
 
    # Proxmox Connection Settings
    username = "${var.proxmox_username}"
    insecure_skip_tls_verify = true
    
    # VM General Settings
    node                 = "${var.proxmox_node}"
    vm_id                = "999"
    vm_name              = "ubuntu-server-24.04.1-template"
    template_description = "Ubuntu Server Noble Image"
    machine              = "q35"

    # VM OS Settings
    boot_iso {
        iso_file         = "local:iso/ubuntu-24.04.1-live-server-amd64.iso"
        iso_storage_pool = "local"
        unmount          = true
    }

    # VM System Settings
    qemu_agent = true

    # VM Hard Disk Settings
    scsi_controller = "virtio-scsi-pci"

    disks {
        disk_size         = "20G"
        format            = "raw"
        storage_pool      = "local-lvm"
        type              = "virtio"
    }

    # VM CPU Settings
    cores = "2"
    
    # VM Memory Settings
    memory = "4096" 

    # VM Network Settings
    network_adapters {
        model    = "virtio"
        bridge   = "vmbr0"
        firewall = "false"
    } 

    # VM Cloud-Init Settings
    cloud_init              = true
    cloud_init_storage_pool = "local-lvm"

    # PACKER Boot Commands
    boot_command = [
        "<esc><wait>",
        "e<wait>",
        "<down><down><down><end>",
        "<bs><bs><bs><bs><wait>",
        "autoinstall ds=nocloud-net\\;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ ---<wait>",
        "<f10><wait>"
    ]

    boot                    = "c"
    boot_wait               = "10s"
    communicator            = "ssh"

    # PACKER Autoinstall Settings
    # http_content rather than http_directory: user-data is a template and
    # must be rendered before it is served. Both files must be listed -
    # http_content replaces the directory wholesale, and the autoinstall
    # fetches /meta-data as well as /user-data.
    http_content = {
        "/meta-data" = file("${path.root}/http/meta-data")
        "/user-data" = templatefile("${path.root}/http/user-data.pkrtpl.hcl", {
            bootstrap_keys      = local.bootstrap_keys
            admin_password_hash = var.admin_password_hash
        })
    }

    ssh_username            = "admin"

    ssh_private_key_file    = "~/.ssh/id_rsa"

    # Raise the timeout, when installation takes longer
    ssh_timeout             = "30m"
    ssh_pty                 = true

    tags = "template;noble"
}

# Build Definition to create the VM Template
build {

    name    = "ubuntu-server-24.04.1-template"
    sources = ["source.proxmox-iso.ubuntu-server-noble"]

    # Provisioning the VM Template for Cloud-Init Integration in Proxmox #1
    provisioner "shell" {
        inline = [
            "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 1; done",
            "sudo rm /etc/ssh/ssh_host_*",
            "sudo truncate -s 0 /etc/machine-id",
            "sudo apt -y autoremove --purge",
            "sudo apt -y clean",
            "sudo apt -y autoclean",
            "sudo cloud-init clean",
            "sudo rm -f /etc/cloud/cloud.cfg.d/subiquity-disable-cloudinit-networking.cfg",
            "sudo rm -f /etc/netplan/00-installer-config.yaml",
            "sudo sync"
        ]
    }

    # Provisioning the VM Template for Cloud-Init Integration in Proxmox #2
    provisioner "file" {
        source      = "files/99-pve.cfg"
        destination = "/tmp/99-pve.cfg"
    }

    # Provisioning the VM Template for Cloud-Init Integration in Proxmox #3
    provisioner "shell" {
        inline = [ "sudo mv /tmp/99-pve.cfg /etc/cloud/cloud.cfg.d/99-pve.cfg" ]
    }

    # Add additional provisioning scripts here
    # ...
}