# Install

```sh
chmod +x ~/.config/scripts/models/*.sh ~/.config/scripts/models/*.py
cp ~/.config/scripts/models/*.desktop ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
cp ~/.config/scripts/models/*.service ~/.config/systemd/user/
systemctl --user daemon-reload
```

# Local hooks (Qwen Code on the desktop)

```sh
# merge gufo-hooks.json into ~/.qwen/settings.json
# SessionStart -> gufo-load.sh, SessionEnd -> gufo-session-stop.sh
```

