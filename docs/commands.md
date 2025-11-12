# Commands

```console
$ stat --format "%A %a %n" /etc/ssh/ssh_host_ed25519*
-rw------- 600 /etc/ssh/ssh_host_ed25519
-rw------- 600 /etc/ssh/ssh_host_ed25519.pub
$
$ stat --format "%A %a %n" ~/.ssh/id_ed25519*
-rw------- 600 ~/.ssh/id_ed25519
-rw-r--r-- 644 ~/.ssh/id_ed25519.pub
```

```shell
ssh-keygen \
    -o -a 100 \
    -t ed25519 \
    -f ~/.ssh/id_ed25519 \
    -C "$(id --user --name)@$(hostname --short)"
```

```shell
ssh-keygen \
    -o -a 100 \
    -t ed25519 \
    -f /etc/ssh/ssh_host_ed25519 \
    -C "$(hostname --short)"
```

## Secrets

### Setting up sops-nix with Multiple Machines

When you have multiple machines (e.g., `machine1` and `machine2`) that need to decrypt the same `common.yaml` file, you need to add both machines' SSH host keys as recipients in the sops configuration.

#### Step 1: Generate SSH Host Keys on Each Machine

On **Machine 1**:

```shell
sudo ssh-keygen -t ed25519 -f /etc/ssh/ssh_host_ed25519
```

On **Machine 2**:

```shell
sudo ssh-keygen -t ed25519 -f /etc/ssh/ssh_host_ed25519
```

```shell
NIX_PATH=nixpkgs=channel:nixpkgs-unstable \
  nix-shell \
  --packages sops ssh-to-age \
  --run 'sops --check-for-updates --version; ssh-to-age -version'
```

#### Step 2: Convert SSH Host Keys to Age Public Keys

On **Machine 1**, get the age public key:

```shell
NIX_PATH=nixpkgs=channel:nixpkgs-unstable \
  nix-shell \
  --packages ssh-to-age \
  --run 'sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age'
```

```shell
nix shell nixpkgs#ssh-to-age --command sh -c "sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age"
```

```shell
nix shell nixpkgs#ssh-to-age --command sh -c "cat ~/.ssh/id_ed25519.pub | ssh-to-age"
```

This outputs something like: `age1w8t8clnl3jrgt7k3avhqec03gsgq7xz3kdjye8sftg59x0qm7gcqgv66wc`

On **Machine 2**, get the age public key:

```shell
nix shell nixpkgs#ssh-to-age --command sh -c "sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age"
```

```shell
nix shell nixpkgs#ssh-to-age --command sh -c "cat ~/.ssh/id_ed25519.pub | ssh-to-age"
```

This outputs something like: `age1m0kmjgwc30rhkfavuw5qnqv9km9r3npagl0ethsjte82qmqtx4esh3zwyl`

#### Step 3: Create `.sops.yaml` Configuration

Create a `.sops.yaml` file in the root of your repository with both machine keys:

```yaml
# .sops.yaml
keys:
  - &machine1 age1w8t8clnl3jrgt7k3avhqec03gsgq7xz3kdjye8sftg59x0qm7gcqgv66wc
  - &machine2 age1m0kmjgwc30rhkfavuw5qnqv9km9r3npagl0ethsjte82qmqtx4esh3zwyl
  - &user1 age1youruserkey1234567890abcdefghijklmnopqrstuvwxyz123456

creation_rules:
  - path_regex: secrets/common.yaml$
    key_groups:
      - age:
          - *machine1
          - *machine2
          - *user1
  - path_regex: secrets/machine1-specific.yaml$
    key_groups:
      - age:
          - *machine1
          - *user1
  - path_regex: secrets/machine2-specific.yaml$
    key_groups:
      - age:
          - *machine2
          - *user1
```

**Note**: Replace the `user1` age key with your actual user age key (from `~/.config/sops/age/keys.txt`).

#### Step 4: Re-encrypt Existing Secrets

After updating `.sops.yaml`, you need to update the existing `common.yaml` file to include both machine keys:

```shell
# This will re-encrypt the file with all keys specified in .sops.yaml
NIX_PATH=nixpkgs=channel:nixpkgs-unstable \
  nix-shell \
  --packages sops \
  --run "SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops updatekeys secrets/common.yaml"
```

```shell
nix shell nixpkgs#sops --command sh -c "SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops updatekeys secrets/common.yaml"
```

#### Step 5: Verify the Keys

Check that both keys are present in the encrypted file:

```shell
grep -A 20 "sops:" secrets/common.yaml
```

You should see both `age` recipients listed with their encrypted file blocks.

#### Step 6: Test Decryption on Each Machine

On **Machine 1**:

```shell
# Using the host key
NIX_PATH=nixpkgs=channel:nixpkgs-unstable \
  SOPS_AGE_KEY_FILE=/etc/ssh/ssh_host_ed25519 \
  nix-shell \
  --packages sops ssh-to-age \
  --run "sops --decrypt secrets/common.yaml"
```

On **Machine 2**:

```shell
# Using the host key
NIX_PATH=nixpkgs=channel:nixpkgs-unstable \
  SOPS_AGE_KEY_FILE=/etc/ssh/ssh_host_ed25519 \
  nix-shell \
  --packages sops ssh-to-age \
  --run "sops --decrypt secrets/common.yaml"
```

#### Important Notes

1. **User Keys**: You should also include your personal age key (converted from `~/.ssh/id_ed25519`) so you can edit secrets from your development machine.

2. **Key Order**: The order of keys in `.sops.yaml` doesn't matter; all listed keys will be able to decrypt the file.

3. **Updating Keys**: If you add a new machine later, update `.sops.yaml` and run `sops updatekeys` on all affected secret files.

4. **Machine-Specific Secrets**: Use separate secret files (like `machine1-specific.yaml`) for secrets that should only be accessible to specific machines.

5. **Security**: Never commit unencrypted secrets or private keys to your repository. The `.sops.yaml` file contains only public keys, which is safe to commit.

#### Converting SSH Keys to Age Format

The sops-nix module can automatically convert SSH host keys to age format. In your NixOS configuration:

```nix
{
  sops = {
    defaultSopsFile = ../secrets/common.yaml;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519" ];
    # This is optional and will automatically convert the SSH key to age format
  };
}
```
