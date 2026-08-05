# Codex Task: Complete the WireGuard Deployment

## Purpose

Complete and validate this Ansible repository.

The repository configures two Coolify VPS hosts as WireGuard peers.

The central WireGuard endpoint is the hub.

Grafana runs in the home network.

Prometheus and Loki run on each VPS.

## Required input

Ask the operator for these values only when they are not present:

- VPS 1 SSH address
- VPS 2 SSH address
- SSH user
- home LAN CIDR
- VPS 1 WireGuard address
- VPS 2 WireGuard address
- central WireGuard endpoint
- central WireGuard public key
- VPS private keys
- optional pre-shared keys
- optional VPN health-check address

## Required behavior

1. Update the inventory.
2. Update the group variables.
3. Put secret values only in the Vault file.
4. Keep the Vault file outside Git.
5. Validate all YAML files.
6. Run the Ansible syntax check.
7. Run Ansible check mode.
8. Do not restart Docker without explicit operator approval.
9. Do not expose ports 9090 or 3100 on the public interface.
10. Report all required manual WireGuard endpoint actions.

## Acceptance criteria

- `wg-quick@wg0` is enabled.
- `wg0` has the configured VPN address.
- The VPS can reach the configured home-network health-check IP.
- Grafana can reach Prometheus and Loki through the VPN.
- Public access to ports 9090 and 3100 is not configured.
- A second Ansible run produces no unexpected changes.
