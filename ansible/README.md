# Ansible

For the machines that NixOS doesn't manage: Debian servers, and Proxmox.

| Playbook | What it does |
|---|---|
| `01-bootstrap.yaml` | updates, an `admin` user with our key, and SSH without root or passwords |
| `02-kubernetes.yaml` | everything a node needs before `kubeadm init` or `kubeadm join` |
| `03-proxmox.yaml` | updates, metrics, mail, a login that can only look, and OpenTofu's user |

A new host only has root, so its first run is different:

```
just ansible 01-bootstrap -e login=root --limit kube01
just ansible 02-kubernetes --limit kube01
```

All of them can run again at any time. After the first run, `--check --diff` only shows what would
change. Addresses come from [`lab.nix`](../lab.nix), except for those of the Kubernetes nodes.

## Tests

`just test-ansible` starts a new Debian VM and runs the first two playbooks on it, like on a new
server. Then it runs them again, which mustn't change anything, restarts the VM, and checks that
root is locked out and that `kubeadm` would start a cluster there. GitHub does the same after every
push. Proxmox needs its own image, so that playbook is only linted.

## Proxmox

```
just ansible 03-proxmox                # set it up
just ansible 03-proxmox --tags update  # install updates, and say if it needs a restart
```

It never restarts Proxmox, as that takes every guest down. Never run `01-bootstrap.yaml` on it, as
that locks root out, which Proxmox itself needs. Our guests are in
[`tofu`](../tofu).
