# Ansible: WireGuard für Coolify-VPS

Dieses Repository konfiguriert zwei Debian- oder Ubuntu-VPS als WireGuard-Peers eines zentralen WireGuard-Endpunkts.

## Zielarchitektur

```text
Heimnetz / Coolify-Master / Grafana
            |
   WireGuard-Endpunkt
        WireGuard
         /     \
        /       \
   VPS 1          VPS 2
   wg0            wg0
   Prometheus     Prometheus
   Loki           Loki
```

WireGuard läuft direkt auf dem VPS-Host. Prometheus und Loki bleiben normale Coolify-Ressourcen. Ihre Ports werden ausschließlich an die jeweilige WireGuard-IP gebunden.

## Inhalt

- reproduzierbare WireGuard-Installation
- WireGuard-Konfiguration über Ansible
- optionale Docker-Systemd-Abhängigkeit
- verschlüsselte Secrets über Ansible Vault
- Beispiel für Prometheus und Loki in Coolify
- Prüf-Playbook für VPN und Monitoring
- `AGENTS.md` und `CODEX_TASK.md` für die Übergabe an Codex

## Voraussetzungen

Auf dem Verwaltungsrechner:

```bash
sudo apt install ansible
```

Alternativ:

```bash
python3 -m pip install --user ansible-core
```

Auf den VPS:

- Debian oder Ubuntu
- SSH-Zugriff mit einem Benutzer, der `sudo` verwenden darf
- Python 3
- Coolify und Docker dürfen bereits installiert sein

## 1. Repository vorbereiten

```bash
cp examples/vault.yml.example inventory/production/group_vars/all/vault.yml
```

Bearbeite anschließend:

- `inventory/production/hosts.yml`
- `inventory/production/group_vars/all/main.yml`
- `inventory/production/group_vars/all/vault.yml`

### Lokale SSH-Schlüssel

Die SSH-Schlüssel für die beiden VPS liegen lokal im ignorierten Verzeichnis
`inventory/production/keys/`:

```text
inventory/production/keys/vps1
inventory/production/keys/vps2
```

Die Zuordnung erfolgt in `inventory/production/hosts.yml` über
`ansible_ssh_private_key_file`. Der Pfad wird aus `inventory_dir` und dem
Repository-Verzeichnis zusammengesetzt; ein Benutzer-spezifischer absoluter
Pfad ist daher nicht erforderlich.

Setze die privaten Schlüssel auf sichere Dateirechte:

```bash
chmod 600 inventory/production/keys/vps1 inventory/production/keys/vps2
```

Die zugehörigen öffentlichen Schlüssel müssen auf den VPS in der
`authorized_keys`-Datei des jeweiligen `ansible_user` installiert sein. Das
Verzeichnis `inventory/production/keys/` darf nicht in Git aufgenommen werden.

### Lokale Vault-Werte

In `inventory/production/group_vars/all/vault.yml` werden neben den
WireGuard-Schlüsseln auch die Verbindungsdaten pro VPS gepflegt:

- `vault_ansible_host_hosts`: öffentliche VPS-Adressen
- `vault_ansible_host_users`: SSH-Benutzer
- `vault_wireguard_addresses`: WireGuard-Adressen der VPS
- `vault_wireguard_private_keys`: private WireGuard-Schlüssel
- `vault_wireguard_preshared_keys`: optionale Pre-Shared Keys
- `vault_wireguard_endpoint`: öffentlicher WireGuard-Endpunkt einschließlich Port
- `vault_wireguard_peer_public_key`: öffentlicher WireGuard-Schlüssel des Endpunkts
- `vault_wireguard_healthcheck_ip`: optionale erreichbare Testadresse im Heimnetz

Die Datei muss vor dem Commit mit Ansible Vault verschlüsselt werden:

```bash
ansible-vault encrypt inventory/production/group_vars/all/vault.yml
```

## 2. WireGuard-Schlüssel erzeugen

Auf einem sicheren Linux-System:

```bash
umask 077
wg genkey | tee vps1-private.key | wg pubkey > vps1-public.key
wg genkey | tee vps2-private.key | wg pubkey > vps2-public.key
```

Trage die privaten Schlüssel in `vault.yml` ein. Trage die öffentlichen Schlüssel bei der Einrichtung der beiden WireGuard-Verbindungen am WireGuard-Endpunkt ein.

Die Konfiguration des WireGuard-Endpunkts liefert dir mindestens:

- den öffentlichen Schlüssel des WireGuard-Endpunkts
- den öffentlichen Endpoint oder MyFRITZ!-Hostnamen
- den WireGuard-Port
- die für den Peer vorgesehenen Netze

Übernimm diese Werte in die Ansible-Variablen.

## 3. Vault verschlüsseln

```bash
ansible-vault encrypt inventory/production/group_vars/all/vault.yml
```

## 4. Verbindung testen

```bash
ansible-playbook playbooks/ping.yml --ask-vault-pass
```

## Ausführung mit Docker

Das Ansible-Playbook kann auf einem Provisionierungsserver in der mitgelieferten
Docker-Umgebung ausgeführt werden. Das Image enthält nur Repository-Dateien;
die Vault-Datei und die SSH-Schlüssel werden zur Laufzeit schreibgeschützt
eingebunden.

Image bauen:

```bash
docker build -t wireguard-home-lab-ansible .
```

Unbeaufsichtigt ausführen. Der Vault-Passwort-Dateipfad muss auf dem
Provisionierungsserver existieren und darf nicht im Repository liegen:

```bash
docker run --rm \
  -v "$PWD/inventory/production/group_vars/all/vault.yml:/workspace/inventory/production/group_vars/all/vault.yml:ro" \
  -v "$PWD/inventory/production/keys:/workspace/inventory/production/keys:ro" \
  -v "/etc/ansible/vault-password.txt:/run/secrets/vault-password:ro" \
  -v "/home/provisioner/.ssh/known_hosts:/root/.ssh/known_hosts:ro" \
  wireguard-home-lab-ansible \
  site.yml --vault-password-file /run/secrets/vault-password
```

Für einen Syntax-Check oder einen Check-Lauf kann der letzte Teil ersetzt
werden:

```text
site.yml --syntax-check --vault-password-file /run/secrets/vault-password
site.yml --check --diff --vault-password-file /run/secrets/vault-password
```

Die Bind-Mounts für `vault.yml`, `inventory/production/keys/` und das Vault-Passwort bleiben
schreibgeschützt. Die SSH-Schlüssel müssen innerhalb des Containers unter
`/workspace/inventory/production/keys/` verfügbar sein; das entspricht der
Pfadangabe im Inventar.

## 5. Syntax prüfen

```bash
ansible-playbook site.yml --syntax-check --ask-vault-pass
```

## 6. Änderungen anzeigen

```bash
ansible-playbook site.yml --check --diff --ask-vault-pass
```

## 7. WireGuard installieren

```bash
ansible-playbook site.yml --ask-vault-pass
```

## 8. VPN prüfen

```bash
ansible-playbook playbooks/verify.yml --ask-vault-pass
```

Zusätzlich auf einem VPS:

```bash
sudo wg show
ip route
ping -c 3 <WIREGUARD_HEALTHCHECK_IP>
```

## Monitoring-Ports in Coolify

Binde die Ports an die WireGuard-IP des jeweiligen VPS.

VPS 1:

```yaml
ports:
  - "<VPS1_WIREGUARD_IP>:9090:9090"
  - "<VPS1_WIREGUARD_IP>:3100:3100"
```

VPS 2:

```yaml
ports:
  - "<VPS2_WIREGUARD_IP>:9090:9090"
  - "<VPS2_WIREGUARD_IP>:3100:3100"
```

Verwende nicht:

```yaml
ports:
  - "9090:9090"
  - "3100:3100"
```

Diese Kurzform bindet die Ports normalerweise an alle Host-Interfaces.

Ein vollständiges Beispiel befindet sich unter:

```text
examples/coolify-monitoring.compose.yml
```

## Grafana-Datenquellen

Grafana läuft im Heimnetz und verwendet beispielsweise:

```text
Prometheus VPS 1: http://<VPS1_WIREGUARD_IP>:9090
Loki VPS 1:       http://<VPS1_WIREGUARD_IP>:3100
Prometheus VPS 2: http://<VPS2_WIREGUARD_IP>:9090
Loki VPS 2:       http://<VPS2_WIREGUARD_IP>:3100
```

## Docker-Abhängigkeit

Die Option `wireguard_docker_dependency_enabled` erstellt einen systemd-Override:

```text
Docker startet nach wg-quick@wg0.
```

Die Option ist standardmäßig deaktiviert, weil ein Neustart von Docker laufende Anwendungen unterbrechen kann.

Aktivierung:

```yaml
wireguard_docker_dependency_enabled: true
wireguard_restart_docker_when_dependency_changes: false
```

Starte Docker anschließend in einem Wartungsfenster neu:

```bash
sudo systemctl restart docker
```

## Secrets

Diese Werte dürfen nicht in Git gespeichert werden:

- private WireGuard-Schlüssel
- Pre-Shared Keys
- Vault-Passwort

Die Datei `.gitignore` schließt die produktive Vault-Datei aus.

## Wichtige Grenzen

- Das Repository konfiguriert den WireGuard-Endpunkt nicht automatisch.
- Das Repository öffnet keine Ports in der Firewall des VPS-Anbieters.
- Das Repository veröffentlicht keine Prometheus- oder Loki-Ports über die öffentliche IP.
- Die konkreten WireGuard-Netze müssen mit der vom Endpunkt erzeugten Konfiguration übereinstimmen.
