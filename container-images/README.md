# container-images

Dockerfiles for custom container images used in the homelab. There are two kinds:

- **Tooling images**: utility containers that run infrastructure tooling (e.g. Ansible) without installing its dependencies locally or in CI.
- **Service images**: hardened builds of services that run on the homelab hosts, used where the upstream image doesn't fit (wrong base, runs as root, too large).

## Available images

| Directory | Kind | Image | Description |
|-----------|------|-------|-------------|
| `ansible-ubuntu` | Tooling | `dmitryshomrin/ansible` (Docker Hub) | Ansible runtime (`ansible-core`, `ansible`, `ansible-lint`) for running playbooks locally or in CI |
| `dnscrypt-proxy` | Service | `dns-crypt:<version>` (local) | Minimal `scratch`-based, non-root `dnscrypt-proxy` (linux/arm64). Encrypted DNS upstream for Pi-hole |

## Building

### ansible-ubuntu

```bash
cd ansible-ubuntu
docker build -t dmitryshomrin/ansible:latest .
docker push dmitryshomrin/ansible:latest
```

### dnscrypt-proxy

The version is set by the `DNSCRYPT_PROXY_VERSION` build arg. Keep the tag in step with the image reference in
`configuration/roles/docker-compose-services/pihole/templates/docker-compose-pihole.yaml.j2`.

```bash
cd dnscrypt-proxy
docker build --platform linux/arm64 \
  --build-arg DNSCRYPT_PROXY_VERSION=2.1.21 \
  -t dns-crypt:2.1.21 .
```
