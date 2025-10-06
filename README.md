# nix-secrets-example

<!-- markdownlint-disable MD033 -->
<div align="center">
<h1>
<img width="100" src="docs/nixos-ascendancy.png" /> <br>
</h1>
</div>

## Overview

- Convert an `ed25519` SSH key to an `age` key.

```shell
mkdir --parents ~/.config/sops/age

nix-shell --packages ssh-to-age \
  --run \
  "ssh-to-age -private-key -i ~/.ssh/id_ed25519 > ~/.config/sops/age/keys.txt"
```

- Find the public key of an `age` key for current user using `age-keygen` command.

```shell
nix-shell --packages age --run 'age-keygen -y ~/.config/sops/age/keys.txt'
```

- Find the public key of an `age` key for current user using `ssh-to-age` command.

```shell
nix-shell --packages ssh-to-age --run 'cat ~/.ssh/id_ed25519.pub | ssh-to-age'
```

- Find the public key of an `age` key for current machine.

```shell
nix-shell --packages ssh-to-age --run 'sudo cat /etc/ssh/ssh_host_ed25519_key.pub | ssh-to-age'
```

- Edit the secrets file.

```shell
nix-shell --packages sops --run "export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt; sops secrets/common.yaml"
```

## EmergentMind's Nix-Secrets Reference Repository

This is a stripped-down, reference version of EmergentMinds's _private_ Nix-Secrets repo intended to help you set up your own. The actual, _private_ repository is pulled into [EmergentMind's _public_ Nix-Config](https://github.com/EmergentMind/nix-config) to automate provisioning of private information, passwords, and keys across hosts.

For details on how this is accomplished, how to approach different scenarios, and troubleshooting for some common hurdles, please see the article and accompanying YouTube video [NixOS Secrets Management](https://unmovedcentre.com/posts/secrets-management/) available on my website. Note that some of the hierarchy and usage has evolved over time and while I attempt to update the article to match, I will inevitably miss something. Please feel free to let me know if you notice a discrepancy and I will make time to revise.

## What are nix-secrets?

In brief, nix-secrets are collection of "soft" and "hard" secrets. Soft secrets are effectively evaluation-time variables that I don't want in my public nix-config, but don't need to be encrypted. An example of a soft secret is a work email for git. Hard secrets are things like tokens, private ssh keys, and passwords that need encrypting with sops-nix.

## Requirements

Depending on the activity required, some of the following packages will be required but this is all covered in the article. Packages like age, sops, and ssh-to-age aren't necessarily installed on the host so you may need to add them to a temporary shell to perform the required action e.g. `nix-shell --packages nixfmt-rfc-style --run "nixfmt ."`

- age
- git
- nix-shell
- nvim or other editor
- sops-nix
- ssh
- ssh-to-age

## Acknowledgements

This repository would not have been possible without the assistance or community contributions from these amazing people:

- [EmergentMind](https://github.com/EmergentMind/nix-secrets-reference)
- [FidgetingBits](https://github.com/fidgetingbits): [EmergentMind](https://github.com/EmergentMind)'s mentor, accomplice, and wingman.
- [Mic92](https://github.com/Mic92) & [Lassulus](https://github.com/Lassulus): [EmergentMind](https://github.com/EmergentMind)'s nix-config and nix-secrets leverage many of the fantastic tools that these two people maintain, such as [Mic92/sops-nix](https://github.com/Mic92/sops-nix), [nix-community/disko](https://github.com/nix-community/disko), and [nix-community/nixos-anywhere](https://github.com/nix-community/nixos-anywhere).
