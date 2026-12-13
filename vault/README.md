# Vault

Encrypted LUKS image mounted at `~/vault`, unlocked on first access.

### dependencies
```shell
cryptsetup, zenity, libnotify, lsof
```

### install
```shell
# 1. create the vault (1T sparse, only uses what's stored)
truncate -s 1T ~/.vault.img
sudo cryptsetup luksFormat ~/.vault.img
sudo cryptsetup open --allow-discards ~/.vault.img vault
sudo mkfs.ext4 -L vault /dev/mapper/vault
mkdir -p ~/vault && sudo mount /dev/mapper/vault ~/vault && sudo chown $USER: ~/vault

# 2. (optional) move files into the vault
rsync -aHAX ~/documents/ ~/vault/documents/
sudo umount ~/vault && sudo cryptsetup close vault

# 3. install
sudo install -m 755 vault-askpass.sh /usr/local/bin/vault-askpass
sudo install -m 755 vault-unlock.sh  /usr/local/bin/vault-unlock
sudo install -m 755 vault-lock.sh    /usr/local/bin/vault-lock
sudo install -m 755 vault-folders.sh /usr/local/bin/vault-folders
envsubst < vault-open.service | sudo tee /etc/systemd/system/vault-open.service >/dev/null
envsubst < 50-vault.rules | sudo tee /etc/polkit-1/rules.d/50-vault.rules >/dev/null
install -m 644 *.desktop ~/.local/share/applications/

# 4. fstab
envsubst < fstab | sudo tee -a /etc/fstab
sudo systemctl daemon-reload && vault-unlock
```
Delete the originals of anything you moved in step 2 once it works.

### usage
* `vault-unlock` / `vault-lock`
* after boot, opening `~/vault` also unlocks

### exposing a vault folder elsewhere
Add a bind line to `/etc/fstab`, then run `sudo systemctl daemon-reload`:
```
${HOME}/vault/documents  ${HOME}/documents  none  bind,noauto,x-systemd.automount,x-systemd.requires-mounts-for=${HOME}/vault  0 0
```
`vault-lock` and `vault-unlock` pick it up automatically.
