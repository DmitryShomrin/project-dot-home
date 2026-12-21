FROM python:3.14-slim-trixie

ARG ANSIBLE_CORE_VERSION=2.22.1
ARG ANSIBLE_LINT_VERSION=26.11.1

# PYTHONWARNINGS: cryptography deprecates DSA and ansible-core still imports it,
# which prints a warning on every command
ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_ROOT_USER_ACTION=ignore \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONWARNINGS="ignore:DSA is deprecated"

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        openssh-client \
 && rm -rf /var/lib/apt/lists/*

RUN pip install \
        "ansible-core==${ANSIBLE_CORE_VERSION}" \
        "ansible-lint==${ANSIBLE_LINT_VERSION}"

WORKDIR /ansible

CMD [ "ansible-playbook", "--version" ]
