package main

import (
    "log"
    i3 "github.com/mdirkse/i3ipc-go"
)

const gameClass = "YourGameClass"

func main() {
    conn, err := i3.Connect()
    if err != nil {
        log.Fatal(err)
    }

    sub, err := conn.Subscribe("window")
    if err != nil {
        log.Fatal(err)
    }

    for {
        event := <-sub
        if event.Change != "focus" {
            continue
        }

        tree, err := conn.GetTree()
        if err != nil {
            log.Println("Error getting tree:", err)
            continue
        }

        focused := tree.FindFocused(func(n *i3.Node) bool {
            return n.Focused
        })

        if focused == nil {
            continue
        }

        if focused.WindowProperties != nil && focused.WindowProperties.Class == gameClass {
            conn.Command(`mode "nomod"`)
        } else {
            conn.Command(`mode "default"`)
        }
    }
}
