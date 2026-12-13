# Vault

Encrypted folders in a LUKS image.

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
sudo mkdir -p /mnt/vault && sudo mount /dev/mapper/vault /mnt/vault && sudo chown $USER: /mnt/vault

# 2. move folder into the vault
rsync -aHAX ~/documents/ /mnt/vault/documents/
mv ~/documents ~/documents.old && mkdir ~/documents
sudo umount /mnt/vault && sudo cryptsetup close vault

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
Delete `~/documents.old` once it works.

### usage
* `vault-unlock` / `vault-lock`
* after boot, opening `~/documents` also unlocks

### adding a folder
Do step 2 with the vault unlocked (skip its last line), add a bind line to `/etc/fstab`, run `sudo systemctl daemon-reload`.
