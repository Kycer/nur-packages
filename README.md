# nur-packages-template

**A template for [NUR](https://github.com/nix-community/NUR) repositories**

## lamco-rdp-server

[Lamco RDP Server](https://github.com/lamco-admin/lamco-rdp-server) shares a
Wayland desktop over RDP. This package installs only the server from the
upstream Debian packages for `x86_64-linux` and `aarch64-linux`. Nixpkgs treats
its BUSL-1.1 license as unfree.

```sh
NIXPKGS_ALLOW_UNFREE=1 nix build --impure .#lamco-rdp-server
./result/bin/lamco-rdp-server --version
```

With this repository in your flake inputs as `nur-packages`, add the module
and per-host settings to your NixOS configuration. The module registers PAM
for password login and runs `lamco-rdp-server.service` as a systemd user
service in the Wayland session.

```nix
nixosConfigurations.workstation = nixpkgs.lib.nixosSystem {
  modules = [
    ./configuration.nix
    nur-packages.nixosModules.lamco-rdp-server
    {
      nixpkgs.config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "lamco-rdp-server";
      services.lamco-rdp-server = {
        enable = true;
        autoStart = true;
        listenAddress = "127.0.0.1";
        port = 3395;
        openFirewall = false;
        settings = {
          server.view_only = true;
          audio.enabled = false;
          clipboard.enabled = false;
        };
      };
    }
  ];
};
```

This example listens on localhost only. The default is `[::]:3389`.
For LAN access, set `listenAddress` to the host's LAN IP. Setting
`openFirewall = true` opens the selected port for TCP and UDP.

The module writes `/etc/lamco-rdp-server/config.toml`. Use `settings` for
additional TOML sections and keys from `lamco-rdp-server --generate-config`.
Use `listenAddress` and `port` for `server.listen_addr`. Keep secrets out of
`settings` because the generated file is readable in the Nix store.

The service explicitly loads the system configuration, even when a user
configuration exists. By default it starts with each Wayland session that
activates `graphical-session.target`. Set `autoStart = false` to skip login
startup. Manual starts and D-Bus activation remain available.

After rebuilding, manage the service from your Wayland session. Restart it
to apply configuration changes to a running session.

```sh
systemctl --user daemon-reload
systemctl --user restart lamco-rdp-server.service
systemctl --user status lamco-rdp-server.service
journalctl --user -u lamco-rdp-server.service -b
```

## mark-shot

Mark Shot is a screenshot, annotation, and recording tool for `x86_64-linux`
and `aarch64-linux`. This package uses the upstream release binaries.

```sh
nix build .#mark-shot
nix run .#mark-shot
```

With an existing nixpkgs channel, `nix-build -A mark-shot` uses the same package
definition through the NUR entry point.

## sqlmux

SQLMux is a terminal database client with Vim keybindings. This package uses the
upstream release binaries for x86-64 and ARM64 on Linux and macOS.

```sh
nix build .#sqlmux
nix run .#sqlmux
```

With an existing nixpkgs channel, use `nix-build -A sqlmux`.

## winc

[Winc](https://github.com/DEEIX-AI/Winc) is a desktop code editor with Git
integration and a built-in terminal. This package extracts the upstream Debian
packages for `x86_64-linux` and `aarch64-linux` and patches the binaries for Nix.

```sh
nix build .#winc
nix run .#winc
```

With an existing nixpkgs channel, use `nix-build -A winc`.

## Setup

1. Click on [Use this template](https://github.com/nix-community/nur-packages-template/generate) to start a repo based on this template. (Do _not_ fork it.)
2. Add your packages to the [pkgs](./pkgs) directory and to
   [default.nix](./default.nix)
   * Remember to mark the broken packages as `broken = true;` in the `meta`
     attribute, or travis (and consequently caching) will fail!
   * Library functions, modules and overlays go in the respective directories
3. Choose your CI: Depending on your preference you can use github actions (recommended) or [Travis ci](https://travis-ci.com).
   - Github actions: Change your NUR repo name and optionally add a cachix name in [.github/workflows/build.yml](./.github/workflows/build.yml) and change the cron timer
     to a random value as described in the file
   - Travis ci: Change your NUR repo name and optionally your cachix repo name in 
   [.travis.yml](./.travis.yml). Than enable travis in your repo. You can add a cron job in the repository settings on travis to keep your cachix cache fresh
5. Change your travis and cachix names on the README template section and delete
   the rest
6. [Add yourself to NUR](https://github.com/nix-community/NUR#how-to-add-your-own-repository)

## README template

# nur-packages

**My personal [NUR](https://github.com/nix-community/NUR) repository**

<!-- Remove this if you don't use github actions -->
![Build and populate cache](https://github.com/<YOUR-GITHUB-USER>/nur-packages/workflows/Build%20and%20populate%20cache/badge.svg)

<!--
Uncomment this if you use travis:

[![Build Status](https://travis-ci.com/<YOUR_TRAVIS_USERNAME>/nur-packages.svg?branch=master)](https://travis-ci.com/<YOUR_TRAVIS_USERNAME>/nur-packages)
-->
[![Cachix Cache](https://img.shields.io/badge/cachix-<YOUR_CACHIX_CACHE_NAME>-blue.svg)](https://<YOUR_CACHIX_CACHE_NAME>.cachix.org)

