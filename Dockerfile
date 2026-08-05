FROM python:3.12-slim

ENV ANSIBLE_CONFIG=/workspace/ansible.cfg \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update \
    && apt-get install --no-install-recommends --yes openssh-client \
    && pip install --no-cache-dir ansible-core \
    && ansible-galaxy collection install ansible.posix \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
COPY . /workspace

# These paths are mounted at runtime and must exist as mount targets.
RUN mkdir -p /workspace/inventory/production/keys \
    && touch /workspace/inventory/production/group_vars/all/vault.yml \
    && mkdir -p /root/.ssh

ENTRYPOINT ["ansible-playbook"]
CMD ["site.yml"]
