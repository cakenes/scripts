// Force Philips 345E2 DP link to 4 lanes @ HBR2 (same behavior as
// philips-hbr2.sh). Installed setuid-root so the sway session can trigger a
// retrain without sudo; called by workspace-layout.sh on output changes.
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"
)

const (
	link     = "4 0x14\n"
	logPath  = "/var/log/philips-hbr2.log"
	drmDir   = "/sys/class/drm"
	driDir   = "/sys/kernel/debug/dri"
	modelSub = "345E2"
)

func logmsg(format string, a ...any) {
	f, err := os.OpenFile(logPath, os.O_WRONLY|os.O_APPEND|os.O_CREATE, 0o644)
	if err != nil {
		return
	}
	defer f.Close()
	fmt.Fprintf(f, "%s %s\n", time.Now().Format("2006-01-02 15:04:05"), fmt.Sprintf(format, a...))
}

func main() {
	connectors, _ := filepath.Glob(drmDir + "/card*-DP-*")
	for _, c := range connectors {
		edid, err := os.ReadFile(c + "/edid")
		if err != nil || !strings.Contains(string(edid), modelSub) {
			continue
		}
		status, err := os.ReadFile(c + "/status")
		if err != nil || strings.TrimSpace(string(status)) != "connected" {
			continue
		}
		name := c[strings.LastIndex(c, "-DP-")+len("-DP-"):]
		wrote := false
		targets, _ := filepath.Glob(driDir + "/*/DP-" + name + "/link_settings")
		for _, t := range targets {
			if os.WriteFile(t, []byte(link), 0) == nil {
				logmsg("DP-%s: link forced to '4 0x14'", name)
				wrote = true
			}
		}
		if !wrote {
			logmsg("DP-%s: link_settings write failed", name)
		}
	}
}
