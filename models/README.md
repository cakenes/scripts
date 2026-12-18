# Install

```sh
chmod +x ~/.config/scripts/models/*.sh ~/.config/scripts/models/*.py
cp ~/.config/scripts/models/*.desktop ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
cp ~/.config/scripts/models/*.service ~/.config/systemd/user/
systemctl --user daemon-reload
```