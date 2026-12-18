# Install

```sh
chmod +x ~/.config/scripts/models/*.sh ~/.config/scripts/models/*.py
cp ~/.config/scripts/models/*.desktop ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
cp ~/.config/scripts/models/*.service ~/.config/systemd/user/
systemctl --user daemon-reload
```

# LXC hooks (Qwen Code on the server)

```sh
# on the container
mkdir -p /opt/gufo-lxc
cp gufo-lxc-*.sh /opt/gufo-lxc/
chmod +x /opt/gufo-lxc/*.sh
# merge gufo-lxc-hooks.json into ~/.qwen/settings.json
# set model baseUrl to http://<desktop-ip>:8888/v1
# ssh key: ssh-keygen -t ed25519 && ssh-copy-id used@<desktop-ip>
# override desktop address with GUFO_DESKTOP=user@host if needed
```