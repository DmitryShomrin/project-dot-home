# ansible-ubuntu

Ansible control-node image on **Ubuntu 26.04 LTS**. Use it when you want the same userland as the managed hosts.

| | |
|---|---|
| Image | `dmitryshomrin/ansible:<ansible-core version>-ubuntu` |
| Base | `ubuntu:26.04` |
| Contents | `ansible-core`, `ansible-lint` (in a venv at `/opt/ansible`), `openssh-client` |

Only `ansible-core` is installed, not the full `ansible` package. Collections and roles come from
`configuration/requirements.yaml` via `ansible-galaxy`.

## Build

Versions are build args, with defaults set in the Dockerfile:

```bash
docker build \
  --build-arg ANSIBLE_CORE_VERSION=2.22.1 \
  --build-arg ANSIBLE_LINT_VERSION=26.11.1 \
  -t dmitryshomrin/ansible:2.22.1-ubuntu .
```

For CI on amd64 as well as arm64:

```bash
docker buildx build --platform linux/amd64,linux/arm64 \
  -t dmitryshomrin/ansible:2.22.1-ubuntu --push .
```

## Run

From the repository's `configuration/` directory:

```bash
docker run --rm -it \
  -v "$PWD":/ansible \
  -v ~/.ssh:/root/.ssh:ro \
  dmitryshomrin/ansible:2.22.1-ubuntu \
  sh -c 'ansible-galaxy install -r requirements.yaml && ansible-playbook playbooks/main.yaml'
```
