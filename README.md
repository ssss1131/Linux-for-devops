# NC-TTP: Netcracker Table Tennis Platform

[![CI](https://github.com/ssss1131/Linux-for-devops/actions/workflows/ci.yml/badge.svg)](https://github.com/ssss1131/Linux-for-devops/actions/workflows/ci.yml)

Infrastructure for an office table tennis platform: booking the table, match results and Elo rating.
The whole project starts from zero with one command: `tofu apply`.

Course: Linux for DevOps and Cloud (KBTU). Author: Mardan Saulet.

## Architecture

Four Ubuntu 24.04 virtual machines in VirtualBox, private network `192.168.56.0/24`.

| VM | IP | CPU / RAM | What runs there |
|---|---|---|---|
| nc-ttp-web | 192.168.56.10 | 1 / 1 GB | nginx: site, reverse proxy `/api/` and `/elo` |
| nc-ttp-app | 192.168.56.11 | 4 / 4 GB | `nc-ttp` systemd service (port 8080), Docker container `nc-ttp-elo` (port 8081) |
| nc-ttp-db | 192.168.56.12 | 1 / 2 GB | PostgreSQL 16 (port 5432, only from app) |
| nc-ttp-ops | 192.168.56.13 | 1 / 1.5 GB | Ansible control node, node exporter, monitoring configs |

```
browser -> localhost:8080 -> web:80 (nginx) -> /api/ -> app:8080 (systemd service) -> db:5432
                                            -> /elo  -> app:8081 (Docker container)
ops (Ansible) -> SSH -> web, app, db
```

Only the web server is published to the laptop (`localhost:8080 -> web:80`).

## Tools

| Tool | Job |
|---|---|
| OpenTofu | One button: creates the VMs and runs Ansible |
| Vagrant + VirtualBox | Virtual machines, network, bootstrap scripts |
| Azure (optional) | The same 4 servers in the cloud |
| Ansible | Configures every server with roles |
| Ansible Vault | Keeps passwords encrypted in git |
| Docker + Docker Hub | Elo service image `ssss1131/nc-ttp-elo:1.0` |
| ufw | Firewall on every server, deny by default |
| GitHub Actions | CI checks on every push, release of the Docker image |

## Requirements

Windows / Linux / macOS with:

- VirtualBox 7
- Vagrant 2.4
- OpenTofu 1.6 or newer
- About 9 GB of free RAM

## Run from scratch

1. Put the Vault password into `keys/vault_pass` (one line, the file is not in git):

   ```
   mkdir keys
   echo <vault password> > keys/vault_pass
   ```

2. Create everything:

   ```
   cd tofu
   tofu init
   tofu apply
   ```

   This takes about 20 minutes. OpenTofu writes `nodes.json`, Vagrant creates 4 VMs,
   then OpenTofu runs `ansible-playbook site.yml` on the ops VM. The playbook ends with smoke tests.

3. Open `http://localhost:8080` in the browser.

4. Delete everything:

   ```
   tofu destroy
   ```

## Run in Azure

The same Ansible roles and smoke tests also run in Azure. Only the layer that creates servers is different:
`tofu-azure/` instead of `tofu/` and Vagrant. The private IPs are the same, so Ansible needs no changes.

```
az login
$env:ARM_SUBSCRIPTION_ID = az account show --query id --output tsv
cd tofu-azure
tofu init
tofu apply
```

It creates 4 small Ubuntu 24.04 servers, a network, a NAT gateway (internet for servers without a public IP)
and rules: from the internet only port 80 on web and SSH on ops are open. `tofu output site` shows the address.
The project and `keys/` are copied to the ops server, then the same `site.yml` runs there.

The servers use Azure credit while they exist. Delete them with `tofu destroy`.

## Your own Vault password

Without the author's Vault password you can make your own: delete `ansible/group_vars/all/vault.yml`
and create a new one with `ansible-vault create`, using the same two variables
`vault_default_password` and `vault_db_password`.

## Project structure

```
tofu/          OpenTofu for the laptop: VM list (variables.tf), one-button chain (main.tf)
tofu-azure/    OpenTofu for Azure: servers (main.tf), network and rules (network.tf)
Vagrantfile    Reads nodes.json and creates the VMs
bootstrap/     First scripts inside the VMs (ops installs Ansible and keys)
ansible/
  site.yml     Main playbook
  inventory/   Servers and groups
  group_vars/  Variables; all/vault.yml is encrypted with Ansible Vault
  roles/       base, users, filesystem, ssh, packages, firewall,
               web, app, docker, db, ops, smoke
docker/elo/    Dockerfile and code of the Elo service
```

## Smoke tests

The last play of `site.yml` checks the result on every server: users and groups, sudo rules,
directory permissions, SSH keys, password login disabled, firewall, nginx, the systemd service,
the container, PostgreSQL, backups and monitoring. Some tests are negative: the bot cannot read `/etc/shadow`,
ops cannot reach the database port. One test restores the latest backup into a test database.

Run only the tests:

```
vagrant ssh nc-ttp-ops -c "cd /vagrant/ansible && ansible-playbook site.yml --tags smoke"
```

Expected result: `All smoke tests passed` on 4 servers and `failed=0`.

## Backups

The db server makes a backup of the `nc_ttp` database every night at 03:00.

| Part | What it does |
|---|---|
| `nc-ttp-backup.timer` | systemd timer, starts the backup service every day (`Persistent=true`: runs after the laptop was off) |
| `nc-ttp-backup.service` | runs `backup_db.sh`, then `restore_test.sh` |
| `backup_db.sh` | `pg_dump` to `/var/backups/nc-ttp/db`, keeps 7 days, copies the files to ops with `rsync` over SSH |
| `restore_test.sh` | restores the latest backup into a temporary database and checks the tables |
| `restore_db.sh` | restores the real database from a backup (the latest one or a given file) |

If the Azure servers exist, `tofu-azure` writes the IP of the cloud ops server to the file `cloud_ip`.
After `ansible-playbook site.yml --tags db` on the laptop, every backup is also copied to the cloud.
If the cloud does not answer, the local backup still succeeds.

```
vagrant ssh nc-ttp-db -c "sudo systemctl list-timers nc-ttp-backup.timer"
vagrant ssh nc-ttp-db -c "sudo systemctl start nc-ttp-backup.service"
vagrant ssh nc-ttp-db -c "sudo journalctl -u nc-ttp-backup.service -n 20"
vagrant ssh nc-ttp-db -c "sudo /opt/nc-ttp/scripts/restore_db.sh"
```

## CI/CD (GitHub Actions)

`.github/workflows/ci.yml` runs on every push:

| Job | Check |
|---|---|
| Ansible syntax | Vault opens, `ansible-playbook site.yml --syntax-check` |
| OpenTofu validate | `tofu fmt -check`, `tofu validate` |
| Bash scripts | `shellcheck` |
| Docker image test | Builds the Elo image, runs it, checks the API answer and that it is not root |

`.github/workflows/release.yml` builds, tests and pushes `nc-ttp-elo:<version>` to Docker Hub.
Start it with a tag (`git tag v1.1`, `git push --tags`) or with the **Run workflow** button in the Actions tab.

Secrets in GitHub (Settings, Secrets and variables, Actions): `ANSIBLE_VAULT_PASSWORD`, `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`.

`.github/workflows/deploy.yml` is the deploy button. It runs on a self-hosted runner on the laptop
with VirtualBox (label `nc-ttp`). In the Actions tab choose **Deploy**, **Run workflow**,
where to run (`laptop` or `azure`) and an action:

| Action | What it does |
|---|---|
| status | List of servers and their state |
| smoke | Runs the smoke tests |
| apply | `tofu apply`: builds the whole project |
| destroy | `tofu destroy`: deletes all VMs, needs `destroy laptop` or `destroy azure` in the confirm field |

The repository variable `PROJECT_DIR` holds the path of the project folder on the laptop.

## Security

- Groups with least privilege: admin, deploy, audit, bot. Sudo only for the needed commands.
- The application runs as the system user `nc-ttp` without a shell.
- SSH: key login only, password login and root login are disabled.
- ufw on every server: deny incoming by default, open only the ports a role needs.
- The database port is open only for the app server.
- The container runs as a non-root user; it uses host network so ufw rules still work.
- Passwords are in `ansible/group_vars/all/vault.yml`, encrypted with Ansible Vault.
- Backups are readable only by root (`700`), the copy on ops only by `automation_bot`.
- Private keys, the Vault password and the OpenTofu state are in `.gitignore`.

## Useful commands

```
vagrant status                      list of VMs
vagrant ssh nc-ttp-ops              log in to the control node
ansible all -m ping                 check that Ansible reaches all servers
ansible-playbook site.yml           configure everything again (idempotent)
ansible-vault view group_vars/all/vault.yml
tofu plan                           compare the code with the real VMs
```
