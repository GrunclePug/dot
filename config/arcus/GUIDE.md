# Setting up a machine with arcus

How to install a machine from this repository, what to do right after, how to bring an existing Arch install under arcus, and the commands used day to day. Keep it current: when something changes how a machine gets set up, change it here too.

## Install from the Arch ISO

1. **Make the USB stick:** write the [Arch ISO](https://archlinux.org/download/) to it. Without a stick, `crashcart boot` on a laptop cabled to the machine replaces steps 1 to 3.
2. **Boot the ISO** (UEFI or BIOS both work) and get online: wired works by itself; for Wi-Fi run `iwctl`, then `station wlan0 connect <network>`.
3. **Download the installer** from the latest release and start it; `arcus` must sit next to it:
   ```sh
   curl -LO https://github.com/grunclepug/arcus/releases/latest/download/arcus-install
   curl -LO https://github.com/grunclepug/arcus/releases/latest/download/arcus
   chmod +x arcus-install arcus
   ./arcus-install detect
   ./arcus-install
   ```
   To try a build that isn't released, copy both files from `bin/` (after `make build`) onto a second stick, mount it (`mkdir -p /mnt/usb && mount /dev/sdX1 /mnt/usb`) and run `/mnt/usb/arcus-install`.
4. **Answer the screens.** For this repository:
   - Dotfiles: `https://github.com/grunclepug/dot`, clone to `~/builds/dot` (arcus config stays `config/arcus`).
   - Profile: `laptop` or `pc`, `work-laptop` for the work laptop, or `t3box` for the headless box (its own section below); add a theme (`h2o`, `aurora` or `nebula`), `dwm` for an X11 fallback session, and anything else the profile leaves out. `machine` is always on.
   - Enable 32-bit packages for Steam. Leave them off on the t3box.
   - Swap: zram, unless the machine should hibernate. With dotfiles, zram needs the machine module, which the installer writes, so nothing else to pick.
5. **Review**, then press `r` to run and type the disk name to confirm. Press `s` to save the plan in `/root/plan.toml`. From the download directory, `./arcus-install check /root/plan.toml` checks it and `./arcus-install run /root/plan.toml` runs it.
6. When it says `Installed.`: `poweroff`, remove the sticks, boot.

If the install stops, its log is in `/root/arcus-install-*.log` on the ISO (the exact path is printed with the error); after a finished install it is in `/var/log/arcus-install.log`.

## Right after the install

1. Log in on the TTY and start a session: `startw` for stream, or `startx` for dwm where it's on.
2. **Monitors**, in the session: `wmon` saves each one at its native resolution and highest refresh rate, where it is now; kanshi applies that from then on. If they're in the wrong order, arrange them first (`wlr-randr --output DP-3 --left-of DP-2`), then `wmon` again.
3. **Git identity**, kept on the machine (this repository is public):
   ```sh
   touch ~/.gitconfig     # first, so --global writes here and not into dot
   git config --global user.name "<name>"
   git config --global user.email "<email>"
   ```
4. **GitHub sign-in**, once per machine: `gh auth login` (GitHub.com, HTTPS, web browser). Pushing then needs no token. Then the SSH aliases from the private fleet repository:
   ```sh
   git clone https://github.com/grunclepug/fleet ~/builds/fleet
   printf 'Include ~/builds/fleet/ssh_config\n' > ~/.ssh/config
   ```
5. **Syncthing**, set up by hand: open `http://127.0.0.1:8384`, add the other devices, and share `~/Sync` (PC, laptop, phone, t3box) and `~/code` (PC, laptop, t3box). Leave *auto accept* off for every device, so a folder another device offers can't land in a stray directory. On the t3box and the PC, give both folders *trash can* versioning, kept 30 days: Syncthing keeps a copy only of what *another* device changed, so the PC (catching up when it wakes) keeps what the t3box's agents delete, and the t3box, always on, keeps what you delete.
6. **Run `arcus apply` on first boot.** The installer reaches the AUR step before it links dot's approvals into the new home directory. This second apply installs the packages whose current AUR revisions match dot's approvals. Review any new or changed revisions at aurlock's prompt.
7. **Shared drive** (share module): save the TrueNAS login root-only, then `/mnt/share` mounts when opened:
   ```sh
   sudo install -d -m 700 /etc/samba/credentials
   printf 'username=grunclepug\npassword=%s\n' "$(read -rsp 'Password: ' p; echo "$p")" | sudo install -m 600 /dev/stdin /etc/samba/credentials/andromeda
   ```
8. **Rust** (dev module): `rustup default stable && rustup component add rust-analyzer`; rustup installs no toolchain by itself, and Neovim uses its rust-analyzer.
9. **Coding agents:** install Claude Code, Codex and agy with their own installers. Each puts itself in `~/.local/bin` (already on PATH through `.bashrc`) and updates itself (`claude update`, `codex update`, `agy update`). Installers like to append a PATH line to `~/.bashrc` or `~/.bash_profile`, which are dot's files: afterwards, `git -C ~/builds/dot status`, and revert any such line before it gets committed. Clone the private `agents` repo to `~/builds/agents` (plus `~/builds/wpo` and `~/builds/tstack` for skills) and run `~/builds/agents/link` and `~/builds/agents/link status`.
10. **Neovim:** the first start installs the plugins and the other language servers; let it finish.
11. **Check:** `arcus doctor` says no problems, `arcus plan` says nothing to do.
12. Sign in to the apps (Steam, Discord, Obsidian with its vault in `~/Sync`).

## The t3box

The always-on headless machine: agents run there through T3 Code, in a stream session with no monitor where they can run and screenshot the GUIs they build, and it keeps Syncthing's versions, so the PC can sleep. Nobody logs in at it, so it has no keyring; the T3 server and the CLIs keep their secrets in files.

With a test card fitted, keep integrated graphics enabled in UEFI. Boot the ISO in UEFI mode, download the installer and run `./arcus-install detect`. With Intel graphics and an NVIDIA card, the GPU list should include both `0x8086` and `0x10de`. Identify the target NVMe by model and size with `lsblk -d -o NAME,MODEL,SIZE,TRAN`.

1. **Select profile `t3box` and a theme**, the `linux` kernel and zram. Leave dwm and 32-bit packages off. Disk encryption requires someone to unlock the box after a reboot. At the review screen, `s` saves the plan so you can check it with `./arcus-install check /root/plan.toml` before installing.
2. **SSH:** `ssh-copy-id <host>` from the PC and the laptop; everything after this works over SSH.
3. **Run `arcus apply` over SSH** to install the approved T3 Code, browser and input packages. Check `t3 --version` before setting up its service. Follow steps 3 to 5 and 7 to 9 of "Right after the install". For Syncthing's GUI, run `ssh -L 8385:localhost:8384 <host>` and open `http://localhost:8385`. `gh auth login` and the agents' sign-ins (`claude auth login`, `codex login --device-auth`) give a URL and a code for another device; `agy` signs in through a browser (inside VNC or through T3).
4. **Linger**, so the session and T3 run with nobody logged in: `sudo loginctl enable-linger "$USER"`, then `systemctl --user status stream-headless wayvnc`.
5. **Run `t3 up --connect`** to install the T3 user service and sign in with a URL and a code. The `stream-headless` module orders the service after `stream-headless.service` and points it at `wayland-stream`, so its shells can open windows and take screenshots. Turn on approval for new devices, then approve each one with `t3 auth connect-device approve <code>`. Run `t3 browser setup` and `t3 service protect` (they ask for sudo where needed).
6. **Watch or take over the session** from another machine: `ssh -L 5900:localhost:5900 <host>`, then a VNC client on `localhost:5900`.
7. **Check after a reboot** from a T3 shell before the first SSH login. Run `t3 status`, `systemctl --user is-active stream-headless wayvnc syncthing` and `grim /tmp/shot.png`. Finish with `arcus doctor` and `arcus plan` (`arcus doctor` will still note `t3code.service` as unlisted because T3 manages that unit itself).

Docker starts at its first use here (`docker.socket` in the `t3-server` module), so agents have it after a restart too. The other machines still start it by hand.

T3's version comes from t3code-bin through aurlock. `tend` (invoked via `update`) asks before moving the service to a new version because this stops running turns (and refuses inside `t3code.service`, pointing you to `tend restart t3code`). Avoid `t3 update`, which installs a release aurlock hasn't seen.

The installer puts the Intel and NVIDIA drivers in the local `machine` module according to the GPUs it detects, and writes `/etc/mkinitcpio.conf.d/10-arcus.conf` without the `kms` hook when an NVIDIA card is present. After removing a temporary card from an unencrypted box, boot on Intel graphics, run `arcus machine`, review `arcus plan`, run `arcus apply`, then remove `/etc/mkinitcpio.conf.d/10-arcus.conf` and run `sudo mkinitcpio -P` to restore stock initramfs hooks.

## Bring an existing Arch install under arcus

The result is the same machine as a fresh install of the profile.

```sh
git clone https://github.com/grunclepug/dot ~/builds/dot
mkdir -p ~/.config && ln -s ~/builds/dot/config/arcus ~/.config/arcus
curl -LO https://github.com/grunclepug/arcus/releases/latest/download/arcus
sudo install -m 755 arcus /usr/local/bin/arcus && rm arcus   # or build it from a clone, see "Update arcus"
arcus machine        # writes /etc/arcus/modules/machine from this system
arcus on pc          # the profile; takes over what is already installed, installs the rest
arcus on h2o         # a theme, if the profile has none
arcus clean          # removes what no module lists (read its plan first)
```

Then do the steps of "Right after the install" that the machine doesn't have yet. AUR packages another helper installed stay outside aurlock until you adopt them: `aurlock list` shows them, and `aurlock install <pkg>...` reviews and rebuilds them.

## Cheat sheet

### arcus

| Command | Does |
|---------|------|
| `arcus ls` | Profiles and modules, by category: on or off, stack rank, why it's on |
| `arcus plan` | What `apply` would do; changes nothing |
| `arcus apply` | Makes the machine match the host file. Shows its plan and asks once: Enter is a yes if it only adds or updates, otherwise a no with the reason, such as a removal or a file of yours it would replace (`-y` doesn't ask) |
| `arcus on <module or profile>` | Turns it on and records it in the host file; a conflicting module (another theme) is swapped out |
| `arcus off <module or profile>` | Turns it off: removes what it installed or took over, unless another module lists it or it's protected (`-f` also turns off what requires it) |
| `arcus clean` | Removes packages no module lists, marks the rest's install reasons (shows its plan first) |
| `arcus doctor` | Checks state, files and the host file; lists packages no module lists; reports a stale machine module and units, groups and AUR approvals no module lists; `--fix` repairs what is safe |
| `arcus machine` | Writes this machine's module again (kernel, bootloader, filesystems, swap) |
| `arcus claim` | Manages this machine's system state from the account and home it runs in. arcus refuses to change the system from any other, such as a script's temporary `HOME`; needed after renaming your home |
| `arcus update` | Replaces arcus with the latest release, checksum-verified; `doctor` says when one is out |
| `arcus rebuild <package>` | Builds an own build again although its recipe didn't change |
| `arcus new` / `rm` / `mv` | Creates, deletes or renames a module |
| `arcus history` | The latest entries of the state history: each command that changed the machine, with dot's commit (`*`: dot had uncommitted changes) |
| `arcus rollback <entry>` | Puts the host file's profiles and modules back as of an entry and applies them (shows the plan and asks, like `apply`); it doesn't change dot |

`-n` shows the plan without asking or doing anything.

Use `--help` for a command's flags. `on` and `off` accept flags before or after the name, for example `arcus off aurora -f`.

On hosts configured for unattended arcus, update any per-host sudoers rule matching `arcus exec-system -stage *` when upgrading to arcus 0.23.0. Use the installed binary path and verify access with `arcus status --json --probe-sudo`. See the [arcus sudoers rules](https://github.com/grunclepug/arcus/blob/master/docs/configuration.md#passwordless-sudo).

### tend (system updates)

`tend` is a configurable multi-distro system updater (`~/.config/tend/config.toml`). On Arch hosts it is installed as an `arcus` own build at `/usr/bin/tend` via the `tend` module (along with `~/.config/tend/config.toml` and the scripts `t3-service-stale`, `t3-busy` and `agents-pull` in `~/.local/bin`). On Debian/Ubuntu hosts install the standalone release binary at `/usr/local/bin/tend`. `~/.local/bin/update` (from the `shell` module) dispatches to `/usr/bin/tend` if present, else `/usr/local/bin/tend`.

**Install standalone `/usr/local/bin/tend` on Debian / Ubuntu:**

```sh
ARCH=$(uname -m | sed 's/x86_64/amd64/;s/aarch64/arm64/')
VER=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/grunclepug/tend/releases/latest | sed 's|.*/||')
TMP=$(mktemp -d)
curl -fsSL "https://github.com/grunclepug/tend/releases/download/${VER}/SHA256SUMS" -o "$TMP/SHA256SUMS" &&
  curl -fsSL "https://github.com/grunclepug/tend/releases/download/${VER}/tend-linux-${ARCH}" -o "$TMP/tend-linux-${ARCH}" &&
  (cd "$TMP" && sha256sum -c --ignore-missing SHA256SUMS) &&
  sudo install -m 0755 -o root -g root "$TMP/tend-linux-${ARCH}" /usr/local/bin/tend
rm -rf "$TMP"
```

| Command | Does |
|---------|------|
| `tend` (or `update`) | Interactive workflow from `~/.config/tend/config.toml` (missing config = `packages` + `post-checks` only). Here: `dot-pull` -> `packages` (`pacman`/`apt`) -> user steps (`rustup`, `claude`, `codex`, `agy`, and `agents`, which fast-forwards `~/builds/agents` and runs its `link`) -> `arcus apply` -> `aurlock upgrade` (Arch) -> `dot-push` -> read-only `post-checks` -> interactive watched-service prompts. Packages and `arcus` run without another question unless something would be removed or replaced; `aurlock` and the service restarts always ask |
| `tend --skip packages` | Run non-package stages (blocks AUR on Arch if `pacman -Qu` has pending repo updates) |
| `tend --only post-checks` | Review advisories and compare configuration files without upgrading packages |
| `tend check --json` | Read-only status check (`packages`, `aurlock outdated`, config drift, `checkrebuild`, reboot & configured service drift) |
| `tend restart <service>` | Run the configured restart command for a watched `[[service]]` (e.g. `tend restart t3code`; refuses when invoked inside its unit's cgroup) |
| `tend containers --json` | List the Docker containers for Backplane; never starts Docker |
| `tend reboot` | Restart the machine if its own `/etc/tend/reboot.toml` allows it, a restart is due and nothing important runs; `-n` only says what it would do |
| `tend update` | Checksum-verified self-update of standalone `/usr/local/bin/tend` (refuses for package-managed `/usr/bin/tend`; interactive manual `sudo` only; never in `NOPASSWD`) |

After a completed interactive run, enter a file number at the prompt to see a read-only diff or press Enter to finish. On Arch, investigate flagged packages with `checkrebuild -v` before rebuilding. Bundled libraries and optional components can trigger false positives.

**Opt-in `sudoers` for Backplane unattended updates (per-host only; never deployed automatically via `dot`):** write `/etc/sudoers.d/tend` (`chmod 0440`) using the path installed on that host (`/usr/bin/tend` on Arch own-build, `/usr/local/bin/tend` on Debian/Ubuntu) and validate with `sudo visudo -cf /etc/sudoers.d/tend`:

```sudoers
# Arch Linux (/usr/bin/tend own-build) — official repo upgrades only:
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op probe
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op pacman-upgrade

# Arch Linux — optional remote AUR installs (root-equivalent for <user>,
# same trust tier as arcus exec-system; enable ONLY on opted-in hosts):
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op pacman-deps -- *
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op pacman-install-aur -- *
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op pacman-remove -- *

# Every host, with the path of its own tend — the container list, and restarts where
# /etc/tend/reboot.toml allows them:
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op containers
<user> ALL=(root) NOPASSWD: /usr/bin/tend exec-system -proto 1 -op reboot

# Debian 13 / Ubuntu 24.04 / Ubuntu 26.04 (/usr/local/bin/tend standalone):
<user> ALL=(root) NOPASSWD: /usr/local/bin/tend exec-system -proto 1 -op probe
<user> ALL=(root) NOPASSWD: /usr/local/bin/tend exec-system -proto 1 -op apt-upgrade
```

A host that joined with Backplane's **Connect again** has all of these in `/etc/sudoers.d/zz-backplane` already.

**Letting a server restart itself:** `/etc/tend/reboot.toml` turns it on for one machine and lists what makes that machine busy. The file is made by hand, belongs to root, and never goes into `dot`: every machine shares `dot`, and Backplane's key may turn modules on, so a module could opt in a workstation. `~/.local/bin/t3-busy` is the check for a machine that runs T3 Code. See the [README of tend](https://github.com/grunclepug/tend#restarting-the-machine).

**Migrating an existing Arch host from standalone `/usr/local/bin/tend` to the `/usr/bin/tend` own build:**
1. Pull `dot` and run `arcus apply` (builds and installs `/usr/bin/tend`, `aurlock >= 0.6.1`, and `~/.config/tend/config.toml`).
2. Update `/etc/sudoers.d/tend` from `/usr/local/bin/tend` to `/usr/bin/tend` and validate with `sudo visudo -cf /etc/sudoers.d/tend`.
3. Remove the old standalone binary: `sudo rm -f /usr/local/bin/tend`.
4. Run **Refresh** on the host in Backplane.

### crashcart (the Ethernet port as a repair kit)

[`crashcart`](https://github.com/grunclepug/crashcart) helps machines with no screen or no network through a cable from the laptop's Ethernet port. The `crashcart` module (in the `laptop` profile) installs it as an own build at `/usr/bin/crashcart`. On a Debian 13 or Ubuntu 24.04/26.04 laptop, install the release binary at `/usr/local/bin/crashcart` as its [README](https://github.com/grunclepug/crashcart#download) shows; it names the packages it needs.

| Command | Does |
|---------|------|
| `crashcart share` | Gives the machine on the cable internet through the Wi-Fi and shows the address it got |
| `crashcart find` | Finds a device whose address nobody remembers and puts the laptop on its network |
| `crashcart where` | Shows the switch, port and VLAN a cable leads to |
| `crashcart boot` | Network-boots the Arch ISO on a bare machine and opens `arcus-install` on its screen; the disk is still confirmed there |
| `crashcart boot memtest` | Runs a memory test on the machine |
| `crashcart boot debian` | Starts the installer of Debian's stable release on the machine |
| `crashcart shell [command]` | Logs in to the machine `boot` started, or runs a command there, from another terminal |
| `crashcart fetch` | Downloads now what `boot` needs, for when there is no internet |
| `crashcart stop` | Removes what a killed session left behind |

- `share`, `find` and `boot` run until Ctrl-C, then put the port back.
- `share` and `boot` refuse a cable that leads to a real network. There is no way to skip that.
- The machine for `boot` needs network boot (PXE) turned on and Secure Boot off, and at least 3 GB of RAM for the Arch ISO.
- Before going somewhere without internet, run `crashcart fetch` at home. It gets the Arch ISO and the memory test; Debian's installer needs internet anyway.
- The last ten sessions are recorded in `~/.local/state/crashcart/recordings/`, for finding out what went wrong in one.
- If Docker or `ufw` is on, `share` and `boot` print the firewall commands the machine may need, and how to undo them.

### Day to day

- **Edit a file a module deploys in `$HOME`:** edit it in `~/builds/dot`; it's a link, so the change is live. Commit and push.
- **Add or remove a module's file, change `module.toml`, or edit a system file (`system/`):** then `arcus apply`.
- **Turn a module on or off:** `arcus on <module>` / `arcus off <module>`. It only changes this machine; dot changes only when a module or profile does.
- **T3 threads that wait for you:** `t3_pins` shows a red popup for a pinned thread that goes idle and a purple one for any thread with a question or an approval, also above fullscreen windows. A popup stays until you click it or deal with the thread (answer, unpin, snooze or settle it, or get it working), with a sound every 30 seconds. While T3 Code has the focus, new red popups and the repeated sound wait. `pkill -x t3_pins` stops it until the next login. To include other machines' threads, list their SSH aliases in `~/.config/t3_pins/hosts`.
- **T3 Code's Alt menu:** a pacman hook (`t3-keyring` module) patches it out after each t3code-bin update. Where T3 is already installed when the module arrives, run `sudo /usr/local/libexec/t3-no-alt-menu` once and restart T3. If an update prints that the code has changed, the menu is back until the script's pattern is updated.
- **Monitors changed** (another monitor, another desk, a new arrangement): arrange them with `wlr-randr` if needed, then `wmon`. It keeps the profiles for other sets of monitors.
- **Switch theme:** `arcus on h2o` (or `aurora`, `nebula`), then log out and back in.
- **Own builds** (`pkg/<name>/PKGBUILD`): change the recipe and `arcus apply` rebuilds it; bump `_commit` and `pkgver` together to update.
- **System updates:** `update` (wrapper for `tend`): pulls `dot` (replaying local `aurlock` approvals cleanly via data merge), upgrades OS packages (`pacman -Syu` on Arch, `apt-get` on Debian/Ubuntu, refusing Proxmox VE), updates `rustup` and agent CLIs (`claude`, `codex`, `agy`), runs `arcus apply` (asking only about a plan that removes or replaces something, and rebuilding updated own-builds like `aurlock` before AUR upgrades), runs `aurlock upgrade` on Arch, commits and pushes ONLY `approved` changes, reports read-only post-checks (`arcus doctor`, `.pacnew`/`.dpkg-dist`, `checkrebuild`, kernel reboot, `t3code.service` drift), and prompts to restart `t3code.service` last (refusing if run inside `t3code.service`). It stops if `dot` has other uncommitted work. `tend check` or `aurlock outdated` lists pending updates.
- **AUR packages:** a module's new AUR package gets reviewed at aurlock's prompt during `arcus apply` (`-y` skips it until it's approved). Approving writes into dot: commit `approved` and push, and `git pull` brings it to the other machine. aurlock's README has a cheatsheet.
- **Firmware updates** (base module): `fwupdmgr refresh`, then `fwupdmgr get-updates` and `fwupdmgr update`; BIOS updates install on the next reboot.
- **Update arcus:** `arcus update` installs the latest release. On a machine with a clone (`~/code/go/arcus` where you write code, `~/builds/arcus` elsewhere; building needs `go` from the `dev` module): `git pull && make build && sudo make install` in it (build as yourself, install with sudo).
- **Undo a change:** `arcus history` lists the entries; `arcus rollback <entry>` goes back to the state after that entry, so to undo the latest command, roll back to the one before it. It restores which modules are on, not what they contained: if it says dot has moved on since, check out dot's commit from then (`git -C ~/builds/dot log`) to see the modules as they were.
- **Release arcus:** bump `VERSION` in `config.mk`, commit, `git tag v<version> && git push origin master v<version>`; CI tests, builds and publishes the release.

### Where things are

| Path | What |
|------|------|
| `~/builds/dot/config/arcus` (`~/.config/arcus` links here) | Modules, profiles |
| `~/.local/state/arcus/host.toml` | This machine: its profile and its own modules (not in dot) |
| `~/.config/aurlock/approved` (links to `modules/aurlock/home/.config/aurlock/approved`) | AUR approvals, tracked in dot |
| `/etc/arcus/modules/machine` | The machine module (root-owned, not in dot) |
| `/etc/samba/credentials/andromeda` | The shared drive's login (root-only, not in dot) |
| `/etc/wireguard/mullvad.conf` | Mullvad WireGuard config for the `torrent` module's `mullvad-netns.service` (root-only, `chmod 600`, not in dot) |
| `~/.local/share/arcus/modules` | This machine's own modules, such as `trial` for packages being tried out (not in dot) |
| `~/.config/kanshi/config` | This machine's monitor profiles, written by `wmon` (not in dot) |
| `~/.config/t3_pins/hosts` | SSH aliases of the other machines whose T3 threads alert here, one per line; the machine's own is skipped (not in dot) |
| `~/.config/theme` | The active theme's shared colours (`colors.sh`, `colors.css`, `Xresources`); each app's own sit next to its config, such as `~/.config/foot/theme.ini` |
| `~/Pictures/wallpaper.png` | The active theme's wallpaper, if it has one (the file it replaced is kept in `~/Pictures/.arcus/wallpaper.png/orig`) |
| `~/.local/state/arcus`, `/var/lib/arcus` | What arcus has done (state, ledgers) |
| `~/.local/state/arcus/history` | The state history, a git repository only you can read (not in dot; `rm -rf` it to drop the history) |
| `~/.cache/arcus` | Own builds: their packages and sources |
| `/var/log/arcus-install.log` | The install log |
