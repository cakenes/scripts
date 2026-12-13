# Vault

Encrypted folders (gocryptfs).

### dependencies
```shell
gocryptfs, zenity, libnotify, lsof
```

### install
```shell
# 1. create the vault
mkdir ~/.vault && gocryptfs -init ~/.vault
sudo mkdir /mnt/vault && sudo chown $USER: /mnt/vault

# 2. install
sudo install -m 755 vault-askpass.sh /usr/local/bin/vault-askpass
sudo install -m 755 vault-unlock.sh  /usr/local/bin/vault-unlock
sudo install -m 755 vault-lock.sh    /usr/local/bin/vault-lock
sudo install -m 755 vault-folders.sh /usr/local/bin/vault-folders
envsubst < 50-vault.rules | sudo tee /etc/polkit-1/rules.d/50-vault.rules >/dev/null
install -m 644 *.desktop ~/.local/share/applications/

# 3. move folder into the vault
gocryptfs ~/.vault /mnt/vault
rsync -aHAX ~/documents/ /mnt/vault/documents/
mv ~/documents ~/documents.old && mkdir ~/documents
fusermount3 -u /mnt/vault

# 4. fstab
envsubst < fstab | sudo tee -a /etc/fstab
sudo systemctl daemon-reload && sudo systemctl start "$(systemd-escape -p --suffix=automount ~/documents)"
```
Delete `~/documents.old` once it works.

### usage
* `vault-unlock` / `vault-lock`
* after boot, opening `~/documents` also unlocks

### adding a folder
Do step 3, add a bind line to `/etc/fstab`, run `sudo systemctl daemon-reload`.
