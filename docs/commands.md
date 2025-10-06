# Commands

```console
$ stat --format "%A %a %n" /etc/ssh/ssh_host_ed25519_key*
-rw------- 600 /etc/ssh/ssh_host_ed25519_key
-rw------- 600 /etc/ssh/ssh_host_ed25519_key.pub
$
$ stat --format "%A %a %n" ~/.ssh/id_ed25519*
-rw------- 600 ~/.ssh/id_ed25519
-rw-r--r-- 644 ~/.ssh/id_ed25519.pub
```
