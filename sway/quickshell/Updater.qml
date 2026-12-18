pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Runs update-os.sh for the launcher's Update tab. The script runs detached
// and writes its log to a file this follows, so an update neither dies with
// Quickshell nor with the tab (unloaded when the launcher closes), and its
// state comes back from the log after a Quickshell restart.
Singleton {
  id: root

  readonly property string script: Quickshell.env("HOME") + "/.config/sway/scripts/update-os.sh"
  readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR")
  property int pacman: 0
  property int aur: 0
  property int mise: 0
  readonly property int total: pacman + aur + mise
  property bool checked: false
  readonly property bool checking: checker.running
  property bool running: false
  property int exitCode: -1
  property bool rebootRecommended: false
  property string log: ""

  // Progress of the running update, from the lines pacman prints: what it
  // is doing and, while downloading and installing, how many packages of
  // how many are done.
  property string phase: ""
  property int done: 0
  property int steps: 0
  readonly property bool countable: phase === "Downloading" || phase === "Installing"

  Component.onCompleted: truncator.running = true

  function check() {
    if (!running && !checking) checker.running = true
  }

  // Forget a finished update's log and result; nothing while one runs.
  // The file goes too, or following it would bring the log back after a
  // Quickshell restart: emptied only when no update holds the lock.
  function reset() {
    if (running || truncator.running) return
    log = ""
    exitCode = -1
    phase = ""
    done = 0
    steps = 0
    if (!truncator.running) truncator.running = true
  }

  // It also runs first of all, before following the log starts: the tab
  // creates this singleton and resets it at once, so a finished update's log
  // must be gone before it is replayed.
  Process {
    id: truncator
    command: ["flock", "-n", root.runtime + "/update-os.lock", "truncate", "-s", "0", root.runtime + "/update-os.log"]
    onExited: if (!follower.running) follower.running = true
  }

  function update() {
    if (running || checking) return
    Quickshell.execDetached([script])
  }

  // update-os.sh marks the start and the end of each update in the log.
  function append(line) {
    if (line === "==> Update started.") {
      log = ""
      exitCode = -1
      rebootRecommended = false
      running = true
      phase = "Starting"
      done = 0
      steps = 0
    }
    if (line.startsWith("==> Reboot recommended")) rebootRecommended = true
    progress(line)
    log += (log.length > 0 ? "\n" : "") + line

    var failed = line.match(/^==> Failed \(exit code (\d+)\)\.$/)
    if (line === "==> Done." || failed) {
      exitCode = failed ? parseInt(failed[1]) : 0
      running = false
      phase = ""
      check()
    }
  }

  function progress(line) {
    var packages = line.match(/^Packages \((\d+)\)/)
    if (packages) steps = parseInt(packages[1])
    else if (line === ":: Synchronizing package databases...") phase = "Synchronizing databases"
    else if (line === ":: Retrieving packages...") { phase = "Downloading"; done = 0 }
    else if (line === ":: Processing package changes...") { phase = "Installing"; done = 0 }
    else if (line === ":: Running post-transaction hooks...") phase = "Running hooks"
    else if (line === "==> Update mise tools.") phase = "Updating mise tools"
    else if (phase === "Downloading" && /^ \S+ downloading\.\.\.$/.test(line)) done = Math.min(done + 1, steps)
    else if (phase === "Installing" && /^(upgrading|installing|reinstalling|downgrading|removing) \S+\.\.\.$/.test(line)) done = Math.min(done + 1, steps)
  }

  Process {
    id: checker
    command: [root.script, "check"]
    stdout: StdioCollector {
      onStreamFinished: {
        var counts = { "pacman": 0, "aur": 0, "mise": 0 }
        text.trim().split("\n").forEach(function(line) {
          var parts = line.split(" ")
          if (parts[0] in counts) counts[parts[0]] = parseInt(parts[1]) || 0
        })
        root.pacman = counts.pacman
        root.aur = counts.aur
        root.mise = counts.mise
        root.checked = true
      }
    }
  }

  // Replays the whole log, then follows it; -F survives the script
  // truncating it at the start of each update.
  Process {
    id: follower
    command: ["tail", "-n", "+1", "-F", root.runtime + "/update-os.log"]
    stdout: SplitParser { onRead: function(line) { root.append(line) } }
  }

  // A log without an end marker after a reboot or a killed update: nothing
  // holds the lock, so it is not running.
  Timer {
    interval: 1000
    running: true
    onTriggered: lockProbe.running = true
  }

  Process {
    id: lockProbe
    command: ["flock", "-n", root.runtime + "/update-os.lock", "true"]
    onExited: function(code) { if (code === 0) root.running = false }
  }
}
