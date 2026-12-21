#cloud-config
autoinstall:
  version: 1
  locale: en_US
  keyboard:
    layout: us
  ssh:
    install-server: true
    allow-pw: false
    disable_root: true
    ssh_quiet_keygen: true
    allow_public_ssh_keys: true
  packages:
    - qemu-guest-agent
    - sudo
  storage:
    layout:
      name: direct
    swap:
      size: 0
  user-data:
    package_upgrade: false
    timezone: Europe/Stockholm
    users:
      - name: admin
        groups: [adm, sudo]
        sudo: ALL=(ALL) NOPASSWD:ALL
        shell: /bin/bash
        # Console password. Supplied at build time via admin_password_hash;
        # never stored in the repository. Unset - the account is locked and
        # reachable by SSH key only.
%{ if admin_password_hash != "" ~}
        lock_passwd: false
        passwd: ${admin_password_hash}
%{ else ~}
        lock_passwd: true
%{ endif ~}
        # Rendered from configuration/files/ssh-keys/ - see bootstrap_key_files
        # in ubuntu-server.pkr.hcl. Deliberately a subset: only the machines
        # that must reach a VM before Ansible first runs. Everything else is
        # installed later by the ssh-authorized-keys role.
        ssh_authorized_keys:
%{ for key in bootstrap_keys ~}
          - ${key}
%{ endfor ~}
