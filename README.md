# nixos-hosts

[![CI](https://github.com/althyria/nixos-hosts/actions/workflows/ci.yml/badge.svg)](https://github.com/althyria/nixos-hosts/actions/workflows/ci.yml)

My home lab as code: fourteen NixOS machines in one flake, with thirteen on Proxmox and a Raspberry
Pi in front.
Network, firewall, single sign-on, secrets and services are all in this repository.

## Architecture

```mermaid
flowchart TD
  internet([Internet]) --> router[House router]
  router -->|"80 and 443"| dns1

  subgraph lab [Lab network]
    dns1["<b>dns1</b>, Raspberry Pi 4<br/>gateway, firewall, DNS, WireGuard"]
    subgraph kanto [kanto, Proxmox]
      vermilion["<b>vermilion</b>, LXC<br/>Traefik, Authelia, CrowdSec"]
      celadon["<b>celadon</b>, VM<br/>Jellyfin, Navidrome, MPD, media stack"]
      saffron["<b>saffron</b>, LXC<br/>Forgejo, Opengist"]
      lavender["<b>lavender</b>, LXC<br/>Prometheus, Loki, Grafana, Alertmanager"]
      cinnabar["<b>cinnabar</b>, VM<br/>CI runner, binary cache"]
      fuchsia["<b>fuchsia</b>, LXC<br/>Minecraft, Factorio, Terraria"]
      route1["<b>route1</b>, LXC<br/>OpenCloud"]
      route2["<b>route2</b>, LXC<br/>Immich"]
      route3["<b>route3</b>, LXC<br/>Vaultwarden"]
      route4["<b>route4</b>, LXC<br/>Borg backups"]
      route5["<b>route5</b>, LXC<br/>SSH tarpit"]
      route6["<b>route6</b>, LXC<br/>Mealie"]
      route7["<b>route7</b>, LXC<br/>Mail relay"]
    end
    dns1 --> vermilion
    dns1 -->|"SSH bots"| route5
    vermilion --> celadon & saffron & lavender & route1 & route2 & route3 & route6
    vermilion & saffron & route3 & route6 -->|mail| route7
    vermilion & celadon & saffron & fuchsia & route1 & route2 & route6 -.->|backups| route4
  end
```

The names follow the Pokémon map. A **region** is a Proxmox node, a **town** runs several
services, and a **route** runs only one.

## Design decisions

- **The lab has its own gateway.** dns1 separates it from the house network, and controls
  routing, DNS and which ports are forwarded.
- **One way in for web traffic.** Traefik ends TLS for every site. A site is either public
  behind CrowdSec, or only reachable from our own networks. That choice is one line per site in
  [`sites.nix`](hosts/common/services/traefik/sites.nix).
- **No secrets in plain text.** They are encrypted with agenix for a YubiKey, then rekeyed so
  each host can only decrypt its own.
- **A person approves every change.** Commits are signed, and SSH and sudo ask for a YubiKey
  touch.
- **Looking needs less access than changing.** A
  [read-only user](hosts/common/global/observer.nix) can show versions, failures and logs through
  a few fixed commands, and never gets a shell.
- **Databases are dumped, not copied.** A copy of a live SQLite file can be corrupt, so borgmatic
  dumps each one and leaves out the raw file.

## CI

Every push to `master` and every pull request:

1. checks the formatting
2. scans the whole git history for secrets
3. evaluates every host
4. builds every host, with the Raspberry Pi on an ARM runner
5. tests our deploy module in a VM

The list of hosts comes from the flake, so a new one is built without touching the workflow. CI
has no keys to the lab.

## Deploying

Most containers deploy themselves. Every few minutes they look for a new commit, and only take it if
it's signed by us and passed CI. Then they check their own health, and roll back if something broke.
That's [a module of its own](modules/nixos/pull-deploy.nix), [tested in a VM](tests/pull-deploy.nix).
The other hosts are deployed by hand, approved with the YubiKey. Our gateway goes back
[by itself](modules/nixos/deploy-guard.nix) if a deploy locks us out.

## Who manages what

| Tool | Manages |
|---|---|
| NixOS | everything inside our hosts |
| [OpenTofu](tofu) | which guests exist, with their processors, memory and disks |
| [Ansible](ansible) | Proxmox itself, and servers with Debian |

## Layout

| Path | Contents |
|---|---|
| [`hosts/kanto`](hosts/kanto) | the machines on Proxmox, as towns and routes |
| [`hosts/dns1`](hosts/dns1) | the Raspberry Pi |
| [`hosts/common`](hosts/common) | settings and services that hosts import |
| [`modules/nixos`](modules/nixos) | reusable modules, such as one for Opengist |
| [`pkgs`](pkgs) | our own packages, such as a patched Jellyfin |
| [`tofu`](tofu) | our guests on Proxmox |
| [`ansible`](ansible) | playbooks for Proxmox and Debian |
| [`lab.nix`](lab.nix) | every address, in one place |

## Usage

```sh
just build <host>             # build it locally
just deploy <host>            # build, copy and switch, needs a YubiKey touch
just status                   # compare what every host runs with this repository
just observe <host> problems  # look at a host without being able to change it
```

## Roadmap

- [ ] A dashboard of every service, generated from `sites.nix`
- [ ] Offsite backups next to the onsite ones
- [ ] A second Proxmox node, as the next region
