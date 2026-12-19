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

# LXC (Qwen Code on the server, 192.168.1.22)

```sh
# on the container
mkdir -p /opt/gufo-lxc ~/.config/systemd/user ~/.local/share/qwen ~/.qwen
cp ~/.config/scripts/models/gufo-lxc-*.sh /opt/gufo-lxc/
chmod +x /opt/gufo-lxc/*.sh
cp ~/.config/scripts/models/qwen-lxc-settings.json ~/.qwen/settings.json
cp ~/.config/scripts/models/qwen-serve.service ~/.config/systemd/user/
printf 'QWEN_SERVER_TOKEN=%s\n' "<same token as laptop>" > ~/.local/share/qwen/qwen-serve.env
chmod 600 ~/.local/share/qwen/qwen-serve.env
ssh-keygen -t ed25519 -N '' -f ~/.ssh/id_ed25519
ssh-copy-id used@192.168.2.10
ssh -o BatchMode=yes used@192.168.2.10 true
systemctl --user daemon-reload
systemctl --user enable --now qwen-serve.service
loginctl enable-linger "$USER"
# override laptop address with GUFO_DESKTOP=user@host if needed
```

# Daemon link (server agent, tools run on laptop)

```sh
# laptop — restart picks up the LAN bind (drops live sessions):
systemctl --user daemon-reload
systemctl --user restart qwen-serve
printf 'QWEN_SERVER_TOKEN=%s\n' "<same token as server>" > ~/.local/share/qwen/qwen-serve.env
chmod 600 ~/.local/share/qwen/qwen-serve.env
qwen daemon link grant server   # copy the printed secret

# server
qwen daemon link add laptop http://192.168.2.10:4170 --allow-http <<< '<secret>'
qwen daemon link list
curl -sf -H "Authorization: Bearer $QWEN_SERVER_TOKEN" \
  'http://192.168.2.10:4170/daemon/status?detail=summary' | jq '.runtime.sessions'

# end-to-end: open http://192.168.1.22:4170 in the laptop browser, then ask the
# session to run `hostname` via a sub-session on the laptop daemon (expect: Debused)
```