# Repository Instructions

## Objective

Configure WireGuard on two Coolify VPS hosts.

The central WireGuard endpoint is the hub.

Grafana runs in the home network.

Prometheus and Loki run on each VPS.

Prometheus and Loki must not be reachable through the public VPS interface.

## Mandatory rules

1. Keep WireGuard on the host operating system.
2. Do not run WireGuard as a Coolify container.
3. Do not commit private keys.
4. Use Ansible Vault for private keys and pre-shared keys.
5. Bind monitoring ports to the WireGuard host IP.
6. Do not bind monitoring ports to `0.0.0.0`.
7. Do not add Docker network routes unless the task explicitly requires them.
8. Keep all changes idempotent.
9. Support Debian and Ubuntu.
10. Do not restart Docker unless a variable explicitly permits it.

## Validation

Run these commands after changes:

```bash
ansible-playbook site.yml --syntax-check --ask-vault-pass
ansible-playbook site.yml --check --diff --ask-vault-pass
```

When Ansible is available, also run:

```bash
ansible-playbook playbooks/ping.yml --ask-vault-pass
```

## Style

Use simple technical English.

Use explicit variable names.

Document all security-relevant defaults.

Do not hide errors with `ignore_errors`.
