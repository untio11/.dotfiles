# Machine Configs

This repository contains the Nix configurations for my machines, managed via a single Nix Flake (`nix-darwin`, `NixOS`, `home-manager` as a system module, and `sops-nix`).

## Machines & Profiles

| Hostname | OS / Platform | Profile File | User | Target |
| :--- | :--- | :--- | :--- | :--- |
| **`Yukomo`** | macOS (`aarch64-darwin`) | [`hosts/yukomo.nix`](./hosts/yukomo.nix) | `robin.kneepkens` | `darwinConfigurations.Yukomo` |
| **`Yukomo-Egg`** | macOS VM (`aarch64-darwin`) | [`hosts/yukomo-egg.nix`](./hosts/yukomo-egg.nix) | `untio11` | `darwinConfigurations.Yukomo-Egg` |
| **`Seliana`** | NixOS (`x86_64-linux`) | [`hosts/seliana/default.nix`](./hosts/seliana/default.nix) | `untio11` | `nixosConfigurations.Seliana` |
| **`gathering-hub`** | NixOS (`x86_64-linux`) | [`hosts/gathering-hub.nix`](./hosts/gathering-hub.nix) | `untio11` | `nixosConfigurations.gathering-hub` |
| **`pokke-village`** | NixOS-WSL (`x86_64-linux`) | [`hosts/pokke-village.nix`](./hosts/pokke-village.nix) | `untio11` | `nixosConfigurations.pokke-village` |

Home Manager is integrated as a `nix-darwin` / NixOS module on every host, so a single system rebuild applies both OS and user configuration.

---

## Setup & Usage

Clone this repository to `~/.config/home-manager`:

```shell
git clone https://github.com/untio11/.dotfiles ~/.config/home-manager
cd ~/.config/home-manager
```

### 1. macOS System Config (`nix-darwin` — `Yukomo` & `Yukomo-Egg`)

Bootstrap `nix-darwin` on a fresh Mac:

```shell
sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin/master#darwin-rebuild -- switch --flake .#Yukomo
```

Apply subsequent changes:

```shell
sudo darwin-rebuild switch --flake .#${HOSTNAME}
# or explicitly:
sudo darwin-rebuild switch --flake .#Yukomo
sudo darwin-rebuild switch --flake .#Yukomo-Egg
```

### 2. NixOS System Config (`Seliana`, `gathering-hub` & `pokke-village`)

Build and activate a NixOS configuration directly from `~/.config/home-manager`:

```shell
sudo nixos-rebuild switch --flake .#${HOSTNAME}
```

*(Note: On `pokke-village`, if `/etc/nixos/flake.nix` is still configured as a wrapper flake pointing to `git+file:/home/untio11/.config/home-manager`, prefer passing `--flake .#pokke-village` directly from this repository so you don't need to update a separate lockfile in `/etc/nixos`).*

---

## Secrets Management (`sops-nix`)

Secrets are encrypted in [`secrets/secrets.yaml`](./secrets/secrets.yaml) using `sops` and Age keys configured in [`.sops.yaml`](./.sops.yaml).

`Yukomo` (via `~/.config/sops/age/keys.txt`), `gathering-hub` (via `/etc/ssh/ssh_host_ed25519_key` and `SOPS_AGE_KEY_CMD`), and `Seliana` (via `/etc/ssh/ssh_host_ed25519_key` and `SOPS_AGE_KEY_CMD`) can decrypt and edit secrets directly:

```shell
sops secrets/secrets.yaml
```

After editing secrets, apply the updated configuration on `gathering-hub` with `sudo nixos-rebuild switch --flake .#gathering-hub` (or on `Seliana` with `sudo nixos-rebuild switch --flake .#Seliana`) so `sops-nix` updates `/run/secrets/*` and `/run/secrets-rendered/*`.

---

## Documentation

- [Gathering Hub — Backup & Disaster Recovery Runbook](./docs/gathering-hub-recovery.md)
