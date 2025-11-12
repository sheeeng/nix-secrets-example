# Commands

## File Statistics about SSH Key Pairs

```console
$ stat --format "%A %a %n" /etc/ssh/ssh_host_ed25519*
-rw------- 600 /etc/ssh/ssh_host_ed25519
-rw------- 600 /etc/ssh/ssh_host_ed25519.pub
$
$ stat --format "%A %a %n" ~/.ssh/id_ed25519*
-rw------- 600 ~/.ssh/id_ed25519
-rw-r--r-- 644 ~/.ssh/id_ed25519.pub
```

## Generate SSH Key Pair for Host

```shell
ssh-keygen \
    -o -a 100 \
    -t ed25519 \
    -f ~/.ssh/id_ed25519 \
    -C "$(id --user --name)@$(hostname --short)"
```

## Generate SSH Key Pair for User

```shell
sudo ssh-keygen \
    -o -a 100 \
    -t ed25519 \
    -f /etc/ssh/ssh_host_ed25519 \
    -C "$(hostname --short)"
```

## Secrets

### Setting up sops-nix with Multiple Machines

When you have multiple machines (e.g., `ExampleMachineOne` and `ExampleMachineTwo`) that need to decrypt the same `common.yaml` file, you need to add both machines' SSH host keys as recipients in the sops configuration.

#### Step 1: Generate SSH Host Keys on Each Machine

On **ExampleMachineOne**:

```shell
sudo ssh-keygen \
    -o -a 100 \
    -t ed25519 \
    -f /etc/ssh/ssh_host_ed25519 \
    -C "$(hostname --short)"
```

On **ExampleMachineTwo**:

```shell
sudo ssh-keygen \
    -o -a 100 \
    -t ed25519 \
    -f /etc/ssh/ssh_host_ed25519 \
    -C "$(hostname --short)"
```

#### Optional: Check SOPS Version

```shell
NIX_PATH=nixpkgs=channel:nixpkgs-unstable \
  nix-shell \
  --packages sops ssh-to-age \
  --run 'sops --check-for-updates --version; ssh-to-age -version'
```

#### Step 2: Convert SSH Host Key Pair to Age Keys

On **ExampleMachineOne**, get the age public key:

```shell
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run 'sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age'

nix shell nixpkgs#ssh-to-age \
  --command sh -c "sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age"
```

```shell
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run 'cat ~/.ssh/id_ed25519.pub | ssh-to-age'

nix shell nixpkgs#ssh-to-age \
  --command sh -c "cat ~/.ssh/id_ed25519.pub | ssh-to-age"
```

On **ExampleMachineOne**, get the age private key:

```shell
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run "ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519 | sudo tee /etc/sops/age/keys.txt"

nix shell nixpkgs#ssh-to-age \
  --command sh -c "ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519 | sudo tee /etc/sops/age/keys.txt"
```

```shell
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run "ssh-to-age -private-key -i ~/.ssh/id_ed25519 | tee ~/.config/sops/age/keys.txt"

nix shell nixpkgs#ssh-to-age \
  --command sh -c "ssh-to-age -private-key -i ~/.ssh/id_ed25519 | tee ~/.config/sops/age/keys.txt"
```

This outputs something like: `age1w8t8clnl3jrgt7k3avhqec03gsgq7xz3kdjye8sftg59x0qm7gcqgv66wc`

On **ExampleMachineTwo**, get the age public key.

```shell
nix shell nixpkgs#ssh-to-age \
  --command sh -c "sudo cat /etc/ssh/ssh_host_ed25519.pub | ssh-to-age"
```

```shell
nix shell nixpkgs#ssh-to-age \
  --command sh -c "cat ~/.ssh/id_ed25519.pub | ssh-to-age"
```

This outputs something like: `age1m0kmjgwc30rhkfavuw5qnqv9km9r3npagl0ethsjte82qmqtx4esh3zwyl`

#### Step 3: Configure `.sops.yaml` File

Configure `.sops.yaml` file in the root of your repository with both machine keys.

```yaml
keys:
  users:
    - &userone_examplemachineone age1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz
    - &usertwo_examplemachinetwo age1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz
  hosts:
    - &examplemachineone age1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz
    - &examplemachinetwo age1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz

creation_rules:
  - path_regex: secrets/common.yaml$
    key_groups:
      - age:
          - *examplemachineone
          - *examplemachinetwo
          - *userone_examplemachineone
          - *usertwo_examplemachinetwo
  - path_regex: secrets/hosts/examplemachineone.yaml$
    key_groups:
      - age:
          - *examplemachineone
          - *userone_examplemachineone
  - path_regex: secrets/hosts/examplemachinetwo.yaml$
    key_groups:
      - age:
          - *examplemachinetwo
          - *usertwo_examplemachinetwo
```

**Note**: Replace the `user1` age key with your actual user age key (from `~/.config/sops/age/keys.txt`).

#### Step 4: Encrypt Existing Secrets with New Keys

After updating `.sops.yaml`, update the existing `common.yaml` file to include both machine keys.

```shell
# Encrypt the file again with all keys specified in .sops.yaml file.
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  SOPS_AGE_KEY_FILE="${HOME}/.config/sops/age/keys.txt" \
  nix-shell \
  --packages sops \
  --run "sops updatekeys secrets/common.yaml"
```

```shell
SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt \
  nix shell nixpkgs#sops --command sh -c "sops updatekeys secrets/common.yaml"
```

#### Step 5: Verify the Keys

Check that both keys are present in the encrypted file:

```shell
grep --after-context=20 "sops:" secrets/common.yaml
```

You should see both `age` recipients listed with their encrypted file blocks.

#### Step 6: Test Decryption on Each Machine

On **ExampleMachineOne**:

```shell
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  SOPS_AGE_KEY_FILE="${HOME}/.config/sops/age/keys.txt" \
  nix-shell \
  --packages sops ssh-to-age \
  --run "sops --decrypt secrets/common.yaml"
```

On **ExampleMachineTwo**:

```shell
NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  SOPS_AGE_KEY_FILE=/etc/sops/age/keys.txt \
  nix-shell \
  --packages sops ssh-to-age \
  --run "sops --decrypt secrets/common.yaml"
```

#### Important Notes

1. **User Keys**: You should also include your personal age key (converted from `~/.ssh/id_ed25519`) so you can edit secrets from your development machine.

2. **Key Order**: The order of keys in `.sops.yaml` doesn't matter; all listed keys will be able to decrypt the file.

3. **Updating Keys**: If you add a new machine later, update `.sops.yaml` and run `sops updatekeys` on all affected secret files.

4. **Machine-Specific Secrets**: Use separate secret files (like `examplemachineone-specific.yaml`) for secrets that should only be accessible to specific machines.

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
