FROM ubuntu:26.04

ARG ANSIBLE_CORE_VERSION=2.22.1
ARG ANSIBLE_LINT_VERSION=26.11.1
ARG DEBIAN_FRONTEND=noninteractive

# PYTHONWARNINGS: cryptography deprecates DSA and ansible-core still imports it,
# which prints a warning on every command
ENV VIRTUAL_ENV=/opt/ansible \
    PATH=/opt/ansible/bin:$PATH \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONWARNINGS="ignore:DSA is deprecated"

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        ca-certificates \
        openssh-client \
        python3 \
        python3-venv \
 && rm -rf /var/lib/apt/lists/*

# Ubuntu's system Python is externally managed (PEP 668), so install into a venv
RUN python3 -m venv "${VIRTUAL_ENV}" \
 && pip install \
        "ansible-core==${ANSIBLE_CORE_VERSION}" \
        "ansible-lint==${ANSIBLE_LINT_VERSION}"

WORKDIR /ansible

CMD [ "ansible-playbook", "--version" ]
