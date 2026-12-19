# Monitor

### install
```shell
go build -o /tmp/philips-hbr2 ~/.config/scripts/monitor/philips-hbr2.go
sudo install -o root -g root -m 4755 /tmp/philips-hbr2 /usr/local/bin/philips-hbr2
sudo install -o root -g root -m 755 ~/.config/scripts/monitor/philips-dpms-wake.sh /usr/local/bin/
sudo install -o root -g root -m 644 ~/.config/scripts/monitor/philips-dpms-wake.service /etc/systemd/system/
sudo install -o root -g root -m 644 ~/.config/scripts/monitor/99-philips-hbr2.rules /etc/udev/rules.d/
sudo udevadm control --reload
sudo systemctl daemon-reload
sudo systemctl enable --now philips-dpms-wake.service
```