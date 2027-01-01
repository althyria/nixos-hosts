# Ansible

For the machines that NixOS doesn't manage: Proxmox, and Debian servers.

| Playbook | What it does |
|---|---|
| `01-bootstrap.yaml` | updates, an `admin` user with our key, and SSH without root or passwords |
| `02-kubernetes.yaml` | builds a cluster, and adds new nodes to it |
| `03-proxmox.yaml` | metrics, mail, snapshots, a login that can only look, and OpenTofu's user |
| `04-kubernetes-upgrade.yaml` | upgrades the cluster, one node at a time |

They're made of the parts in `roles`. All of them can run again at any time. After the first run,
`--check --diff` only shows what would change. Addresses come from [`lab.nix`](../lab.nix).

## Proxmox

```
just ansible 03-proxmox                # set it up
just ansible 03-proxmox --tags update  # install updates, and say if it needs a restart
```

It never restarts Proxmox, as that takes every guest down. Never run `01-bootstrap.yaml` on it, as
that locks root out, which Proxmox itself needs. Our guests are in [`tofu`](../tofu).

Every night it makes a snapshot of route1, and every Sunday of all other guests. It also saves its
own configuration to `/srv/backups/config`, for what this playbook can't know.

### After losing its disk

1. Install Proxmox with the same name and address, and add our key for root.
2. Mount the backup disk at `/srv/backups`, and add it to `/etc/fstab`.
3. Unpack the newest file in `/srv/backups/config` somewhere else, and compare. celadon's graphics
   card needs its settings in `/etc/default/grub` and `/etc/modprobe.d`.
4. Run `just ansible 03-proxmox`.
5. Restore the guests with `pct restore` and `qmrestore`. Borg on route4 has newer files.

## Kubernetes

Its nodes go in the inventory, in `control_plane` or `workers`. A new server only has root, so its
first run is different:

```
just ansible 01-bootstrap -e login=root --limit <node>
just ansible 02-kubernetes
```

For a new version, raise `kubernetes_version` by one at a time and run `04-kubernetes-upgrade`. It
moves the pods away from a node first, and stops when one fails.

## Tests

`just test-ansible` runs them on new VMs, and GitHub does the same after every push. Everything runs
twice, and the second time mustn't change anything.

- `kubernetes` builds a cluster of three, upgrades it, restarts it, and checks that pods on
  different nodes reach each other, and that root is locked out.
- `proxmox` sets up a new Proxmox, loses a guest, and restores it from its snapshot.
