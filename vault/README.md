# Vault

Encrypted folders (gocryptfs). Opening one asks for the password and unlocks them all.

### dependencies
```shell
gocryptfs, zenity, libnotify, lsof
```

### install
```shell
# 1. create the vault (save the master key it prints)
mkdir ~/.vault && gocryptfs -init ~/.vault
sudo mkdir /mnt/vault && sudo chown $USER: /mnt/vault

# 2. scripts, polkit rule, launcher entries
sudo install -m 755 vault-askpass.sh /usr/local/bin/vault-askpass
sudo install -m 755 vault-unlock.sh  /usr/local/bin/vault-unlock
sudo install -m 755 vault-lock.sh    /usr/local/bin/vault-lock
sudo install -m 755 vault-folders.sh /usr/local/bin/vault-folders
envsubst < 50-vault.rules | sudo tee /etc/polkit-1/rules.d/50-vault.rules >/dev/null
install -m 644 *.desktop ~/.local/share/applications/

# 3. move folder contents into the vault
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
* unlock: open `~/documents` or run `vault-unlock`
* lock: `vault-lock` (close anything using the folder first)

### adding a folder
Do step 3 for it, add a bind line to `/etc/fstab` like the `documents` one, then:
```shell
sudo systemctl daemon-reload && sudo systemctl start "$(systemd-escape -p --suffix=automount /path/to/folder)"
```
