# nixos-hosts

NixOS configuration for our home lab: Proxmox guests and a Raspberry Pi.
Open work is in the issues of our private repository `serenity/lab` on Forgejo. This one is public,
so nothing about weak spots goes in its issues or commits. Mention an issue as `serenity/lab#12`,
and close it once it runs.

## Network

```
internet
   |
Asus router, 192.168.50.1 ---- house LAN, 192.168.50.0/24
   |  forwards 80 and 443 to dns1
   |
   |  cable (house, 192.168.50.2)
dns1, Raspberry Pi 4 --------- WireGuard (wg0), 10.161.158.0/24, no peers yet
   |  the same cable (lab, 10.42.0.1)
   |
lab LAN, 10.42.0.0/24
   |
kanto, Proxmox
   |-- vermilion  town, LXC   Traefik, Authelia, CrowdSec, Glance
   |-- celadon    town, VM    Jellyfin, Navidrome, the *arrs, Bazarr, Seerr, qBittorrent, MPD
   |-- saffron    town, LXC   Forgejo, Opengist
   |-- lavender   town, LXC   Prometheus, Loki, Grafana, Alertmanager
   |-- cinnabar   town, VM    Forgejo's runner, and the cache it fills
   |-- fuchsia    town, LXC   Minecraft, Factorio and Terraria servers
   |-- route1     route, LXC  OpenCloud
   |-- route2     route, LXC  Immich
   |-- route3     route, LXC  Vaultwarden
   |-- route4     route, LXC  Borg, our onsite backups
   |-- route5     route, LXC  endlessh, a tarpit for SSH bots
   |-- route6     route, LXC  Mealie, our recipes
   `-- route7     route, LXC  Postfix, sends mail from our services
```

- **dns1** is the lab's gateway and DNS (Pi-hole, then Unbound). Its cable is the lab's only way
  out, so if it breaks, every other host loses internet and names. Deploy it last. It restarts into
  the version before, unless `observer` logs in within 5 minutes of a deploy. `just deploy` does
  that, and `just observe dns1 version` does too.
- **The switch** carries both the house and the lab, as it can't do VLANs and the Pi has one port.
  `hosts/dns1/network.nix` keeps them apart, and `checks.x86_64-linux.dns1-network` tests that.
- **Web traffic** goes to Traefik on vermilion, which passes it on to `<host>.home.arpa`.
- **The homepage**, `home.althyria.dev`, lists everything in `sites.nix` by itself. Give a new site
  its place in `homepage.nix`.
- **Peer traffic** for qBittorrent, port 32372, goes from dns1 straight to celadon.
- **SSH from the internet** only reaches the tarpit on route5: the Asus sends port 22 to 2222 on
  dns1. Never forward 22 to 22, as that's our real SSH.
- **The lab's internet** is capped on dns1 for all hosts together, at 100 Mbit/s down and 15 up.
  That leaves three quarters to the house, and torrents go last. Otherwise they make Jellyfin
  stutter and slow down the house. Uploads to the house itself aren't capped. See `shaping.nix`.
- **CrowdSec** on vermilion keeps every ban. A host whose own logs show attackers, for now route5,
  runs one too and reports to it, see `endlessh.nix`. Both use our fork,
  `nix-flake-crowdsec`. It lives on Codeberg, but we fetch its copy on GitHub, so push to both.
- **MPD** and its music share are open to the house LAN only, without Traefik.
- **Games** on fuchsia are open to the house LAN only too, at `minecraft`, `factorio` and
  `terraria.althyria.dev`. Traefik passes them on, see `traefik/games.nix`. Deploy fuchsia only
  while nobody plays. vermilion deploys itself, and waits for that.
- **Mail** from our services goes to route7, port 25 without a login, which hands it to StartMail. It
  only sends to our own domains, and everything comes from `admin@althyria.dev`.
- **Backups** go to route4 first, then to BorgBase. Once a month each host tests whether it can
  restore its newest one from route4. kanto itself makes snapshots of whole guests every week, and
  of route1 every night, on the same disk. They aren't encrypted.
- **CI** on GitHub decides what may be deployed. cinnabar only builds, and the x86
  hosts copy from its cache. If it's down, they build for themselves. Its jobs can't reach our
  other hosts.
- **Proxmox itself** is set up by `just ansible 03-proxmox`. Never run
  `01-bootstrap.yaml` on it, as that locks root out.
- **Monitoring** covers every host in `lab.nix` and every site in `sites.nix` by itself.
- **Logs** of every host go to lavender's Loki, which keeps them for 30 days. They hold addresses
  and names, so only `grafana-admins` can open Grafana.
- **Alerts** go from lavender to Discord. Only send hosts and states there, no logs or addresses.
  A summary of the tarpit goes there every morning. healthchecks.io tells Discord when lavender
  goes silent, which is how we hear about kanto or our internet being down.
- **Security holes** in what we run are looked up every hour, and go to a channel of their own. A
  new service needs its repository in `hosts/common/global/versions.nix`.
- **DNS** from the lab is forced through Pi-hole, except for Traefik's certificate checks.

Addresses live in `lab.nix`, and those on the house side in `hosts/dns1/vars.nix`. Use them from
there instead of repeating them. Every lab device sets its own address, as only the Asus runs DHCP.
It gives new ones an address of the house. IPv6 stays off on the Asus, as dns1 only does IPv4.

## Layout

| Path | What goes in it |
|---|---|
| `hosts/<region>/towns/<name>` | a host that runs several services |
| `hosts/<region>/routes/<name>` | a host that runs one service |
| `hosts/dns1` | the Pi, which isn't part of a region |
| `hosts/common/global` | what every host gets |
| `hosts/common/optional` | what a host can import: `lxc`, `borgmatic`, `pull-deploy` |
| `hosts/common/services`, `containers` | our own setup of a service, on once imported |
| `modules/nixos` | reusable modules with options, off until enabled, nothing of ours in them |
| `tests` | VM tests of our modules, run with `nix build .#checks.x86_64-linux.<name>` |
| `pkgs`, `overlays` | our own packages, and changes to those in nixpkgs |
| `lib` | `mkHost`, which builds a host from its folder |
| `ansible` | playbooks for what NixOS doesn't manage: Proxmox, and Debian servers |
| `tofu` | which guests exist on Proxmox, for OpenTofu. NixOS manages what's inside them |
| `keys` | public keys: ours, and those our hosts and cache use |
| `secrets/rekeyed` | made by `just secrets`, never edit it by hand |
| `.github`, `.forgejo` | GitHub's checks, and the builds on cinnabar |

A region is a Proxmox host. Kanto is the first, and the next one gets its own region on the same
network. Regions, towns and routes mean something, so don't flatten them.

## Conventions

- **Domains:** shared media and our own tools, like Grafana, are on `althyria.dev`. Personal,
  secure and public services are on `0x3b.sh`.
- **Access:** every site in `traefik/sites.nix` is `lan-only`, unless we decide to make it public
  with `crowdsec`.
- **Data:** native services use `/var/lib`, celadon's containers `/srv/containers`, and big disks
  their own folder in `/srv`.
- **Containers** run as `1000:100`, and tmpfiles creates their folders for that user.
- **Ports** are opened in the file of the service that needs them.
- **Databases** are dumped by borgmatic, never copied live. Add them to the host's `backups.nix`.
- **Comments** are full sentences that say why. Lists of imports get a short heading.
- **Commits** have a short lowercase title, with `- ` bullets directly below it.

## Commands

Their tools come from our dev shell, which direnv opens in this folder. Elsewhere, put
`nix develop -c` in front. Add a tool to `flake.nix` instead of using `nix run nixpkgs#`, which
ignores the version we pinned.

- `just build <host>` and `just deploy <host>`, which needs a YubiKey touch
- `just status` shows which hosts still need a deploy
- `just observe <host> problems`, `status <unit>` or `logs <unit>` looks at a host. It can't
  change anything, so it needs no touch. `network` shows its addresses and queues, and
  `metrics <query>` asks Prometheus on lavender. Add commands in
  `hosts/common/global/observer.nix`
- `just maintain <host> restart <failed unit>` or `deploy` needs no touch either. It only restarts
  what already failed, and only deploys our newest signed commit. On dns1, `profile` logs what its
  processor is busy with. Say so before using these, and don't add any to
  `hosts/common/global/maintenance.nix` without asking
- `just outdated` lists containers with a newer release, `/update-celadon` updates them
- `nix fmt .` formats everything
- `just test-ansible kubernetes` or `proxmox` runs our playbooks on new VMs. Do that after
  changing one
- `nix build .#jellyfin-patched` builds one of our packages
- `just secrets` after changing a secret or adding a host, needs the YubiKey. It generates random
  secrets that don't exist yet from their `generator`, then rekeys

Before every commit, git runs the checks in `hooks.nix`, and so does GitHub. Our dev shell installs
them. Fix what they find instead of skipping them with `--no-verify`.

Flakes only see files git knows about, so `git add` new ones before building.

A refactor shouldn't change what we run. Compare every host before and after:
`nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`

## Deploying by itself

Hosts that import `hosts/common/optional/pull-deploy.nix`, for now all but dns1, cinnabar and
fuchsia, deploy `master` from GitHub within about 5 minutes, once the newest commit is signed and
passed CI. They roll back if they aren't healthy afterwards. **So pushing to `master` deploys to
them.** `just deploy` still works, and lasts until the next push that changes the host. vermilion
waits while someone plays on fuchsia, as that goes through Traefik. celadon waits while someone
watches or listens. They ask lavender whether CI passed, as GitHub only answers our house 60 times
an hour, and GitHub itself when lavender is down. Every host checks the signature on its own. See
`ci-cache.nix`.

## Weekly updates

Every Saturday morning cinnabar updates our inputs, except for those we maintain ourselves, and
builds every x86 host with them. It then opens a pull request on Forgejo with the versions that
change and what broke. GitHub builds the same branch, for dns1. Never merge it in the browser, as
nothing deploys without our signature. `just accept-update` takes over its `flake.lock` in a commit
of our own.

## Adding things

- **A service:** its file in `hosts/common/services`, an import on the host, a site in
  `sites.nix`, and its data in the host's `backups.nix`.
- **A guest on Proxmox:** a line in `tofu/containers.tf` or `tofu/vms.tf`, and its address in
  `lab.nix`. Then `just tofu plan -out next`, and only `just tofu apply next` once someone read it.
  `just tofu-token` makes its login again, and after that or without its state, which is only on
  this PC, add `-var import=true` to the plan.
  Never apply a plan that destroys or replaces something. It can't change celadon's passed-through
  disk and graphics card or route4's backup disk, as only root may.
- **A host:** its address in `lab.nix`, its folder in `flake.nix`, its SSH host key next to its
  configuration, then `just secrets`. If it has a `backups.nix`, that makes its Borg key and
  passphrase too. Once route4 knows the key, create its repository on the new host with
  `borgmatic repo-create --repository onsite --encryption repokey-blake2`. Copy both to the USB
  stick, and its repository key once it has a backup. For
  Grafana's map, give it a place in `map.nix` and a Pokémon in `sprites.nix`, both in
  `hosts/common/services/monitoring/dashboards`.

## Careful

- Minecraft's mods come from our `minecraft-modpack`, which is "All in one: Create" with small
  changes. Change them there and push, then update that input and the hash in `minecraft.nix`
  together. A new Forge goes in `pkgs/forge-server`, and players need the same mods. Removing a mod removes its blocks from the world.
- Never change `system.stateVersion`.
- Never run `agenix generate -f`. It replaces secrets in use, which locks us out of our backups
  and Authelia's database.
- The repository is on GitHub. Secrets only go in as `.age` files.
- Immich can't go back after its database migrates, so a rollback doesn't undo its updates. The
  build stops at a new minor version, see `immich.nix`: read the notes, make a snapshot, then bump.
- Traefik's CrowdSec plugin is fetched when we build, see `traefik/default.nix`. Update its version
  and hash together, as our weekly update doesn't.
- Our Jellyfin patches must match the image, so update the image and nixpkgs together.
