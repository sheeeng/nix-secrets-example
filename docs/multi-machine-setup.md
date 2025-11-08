# Quick Setup Guide: sops-nix with Multiple Machines

This guide helps you set up `common.yaml` to be decryptable by two different machines with different SSH host keys.

## Quick Steps

### 1. Generate SSH Host Keys on Each Machine

**Machine 1:**

```bash
sudo ssh-keygen -t ed25519 -f /etc/ssh/ssh_host_ed25519 -N ""
```

**Machine 2:**

```bash
sudo ssh-keygen -t ed25519 -f /etc/ssh/ssh_host_ed25519 -N ""
```

### 2. Get Age Public Keys from SSH Keys

**Machine 1:**

```bash
nix-shell -p ssh-to-age --run 'sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age'
```

Copy the output (starts with `age1...`)

**Machine 2:**

```bash
nix-shell -p ssh-to-age --run 'sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age'
```

Copy the output (starts with `age1...`)

**Your User Key:**

```bash
nix-shell -p ssh-to-age --run 'cat ~/.ssh/id_ed25519.pub | ssh-to-age'
```

### 3. Update `.sops.yaml`

Edit the `.sops.yaml` file in the repository root and replace the placeholder age keys with your actual keys from step 2.

### 4. Re-encrypt `common.yaml` with All Keys

```bash
nix-shell -p sops --run "SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops updatekeys secrets/common.yaml"
```

### 5. Verify Both Machines Can Decrypt

**On Machine 1:**

````bash
**On Machine 1:**
```bash
SOPS_AGE_KEY_FILE=/etc/ssh/ssh_host_ed25519 \
  nix-shell -p sops ssh-to-age --run "sops --decrypt secrets/common.yaml"
````

**On Machine 2:**

```bash
SOPS_AGE_KEY_FILE=/etc/ssh/ssh_host_ed25519 \
  nix-shell -p sops ssh-to-age --run "sops --decrypt secrets/common.yaml"
```

````

**On Machine 2:**

```bash
SOPS_AGE_KEY_FILE=/etc/ssh/ssh_host_ed25519_key \
  nix-shell -p sops ssh-to-age --run "sops --decrypt secrets/common.yaml"
````

## Understanding the Setup

- **`.sops.yaml`**: Defines which keys can decrypt which files
- **Age keys**: Public keys derived from SSH keys (safe to commit to git)
- **Multiple recipients**: Each encrypted file can have multiple keys that can decrypt it
- **User keys**: Allow you to edit secrets from your development machine

## Common Issues

### "no key available" error

- Make sure the age key is listed in `.sops.yaml`
- Run `sops updatekeys` after modifying `.sops.yaml`

### "cannot read ssh key" error

- The SSH host key doesn't exist, generate it with `ssh-keygen`
- Check file permissions: should be `600` for private keys

### Changes not decrypting on a machine

- After adding new keys to `.sops.yaml`, you must run `sops updatekeys` on each secret file

## In Your NixOS Configuration

```nix
{
  sops = {
    defaultSopsFile = ../secrets/common.yaml;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519" ];
  };
}
```

The `sops-nix` module will automatically:

1. Convert the SSH key to age format
2. Use it to decrypt secrets at boot time
3. Make secrets available to your NixOS configuration
