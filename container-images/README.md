# container-images

Dockerfiles for custom container images used in the homelab. There are two kinds:

- **Tooling images**: utility containers that run infrastructure tooling (e.g. Ansible) without installing its dependencies locally or in CI.
- **Service images**: hardened builds of services that run on the homelab hosts, used where the upstream image doesn't fit (wrong base, runs as root, too large).

## Available images

| Directory | Kind | Image | Description |
|-----------|------|-------|-------------|
| `ansible-ubuntu` | Tooling | `dmitryshomrin/ansible:<ver>-ubuntu` (Docker Hub) | Ansible control node (`ansible-core`, `ansible-lint`) on Ubuntu 26.04 LTS |
| `dnscrypt-proxy` | Service | `dns-crypt:<version>` (local) | Minimal `scratch`-based, non-root `dnscrypt-proxy` (linux/arm64). Encrypted DNS upstream for Pi-hole |

## Building

### ansible-ubuntu

Installs pinned `ansible-core` and `ansible-lint` (build args `ANSIBLE_CORE_VERSION` and `ANSIBLE_LINT_VERSION`),
tagged with the `ansible-core` version and a `-ubuntu` suffix:

```bash
docker build -t dmitryshomrin/ansible:2.22.1-ubuntu ansible-ubuntu
```

When you bump `ansible-core`, check that the collections pinned in `configuration/requirements.yaml` still
support it. `ansible-galaxy` refuses to install a collection whose declared `requires_ansible` range excludes
the installed core.

The image doesn't include `git`, so every role and collection in `requirements.yaml` must come from Galaxy
with a pinned version. An entry with a `src:` git URL fails to install. See the image's README for multi-arch builds and how to run playbooks.

### dnscrypt-proxy

The version is set by the `DNSCRYPT_PROXY_VERSION` build arg. Keep the tag in step with the image reference in
`configuration/roles/docker-compose-services/pihole/templates/docker-compose-pihole.yaml.j2`.

```bash
cd dnscrypt-proxy
docker build --platform linux/arm64 \
  --build-arg DNSCRYPT_PROXY_VERSION=2.1.21 \
  -t dns-crypt:2.1.21 .
```
