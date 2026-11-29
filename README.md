# dotfiles

Personal dotfiles for Linux, managed with [Nix](https://nixos.org) +
[home-manager](https://github.com/nix-community/home-manager).
One repo, one command, and any Linux machine ends up configured the same way.

Windows hosts (e.g. the wezterm side of a WSL setup) are still handled by the
PowerShell installer - see [Windows](#windows).

## What you get

Running the switch builds:

- Nix user packages (ripgrep, fd, fzf, jq, lazygit, Neovim, tmux, git, ranger)
- Tools installed outside Nix so they track upstream releases instead of
  nixpkgs: the coding agents claude-code / codex / pi via their native
  installers, no-mistakes, treehouse, gh-axi, their agent skills, their herdr
  integrations, and herdr as the prebuilt binary from its GitHub releases
- OpenCode and its herdr integration when requested with `--opencode`
- Neovim's toolchain deps from Nix (gcc, make, nodejs, unzip) so treesitter,
  telescope, and Mason's language servers have what they need. LSP servers and
  formatters themselves are still managed by Mason inside Neovim - see
  [Neovim](#neovim-toolchain)
- Shell (zsh, aliases, autosuggestions, syntax highlighting, starship prompt)
- Editor (Neovim config, based on kickstart.nvim, under `home/.config/nvim`)
- Terminal (WezTerm config)
- tmux (config + the agent-status daemon scripts)
- Agent config (`home/AGENTS.md`, symlinked to Claude, Codex, Pi, OpenCode, and Antigravity)
- Nerd Fonts (JetBrains Mono, Hack)

## Design notes

- **Distro-agnostic.** This is standalone home-manager, not NixOS and not
  nix-darwin. It runs on any Linux distribution (Ubuntu, Fedora, Arch, Debian,
  WSL, ...) without touching the system package manager. Nothing here calls
  `apt`/`dnf`/`pacman`.
- **Stable by default.** `flake.nix` pins nixpkgs and home-manager to the
  current stable NixOS release (`nixos-26.05` / `release-26.05`). To upgrade,
  bump both branch numbers together and run `./install.sh`.
- **Edit-in-place.** The real config files live under `home/`. `home.nix` uses
  `mkOutOfStoreSymlink` to point `~/.config/nvim`, `~/.config/wezterm`,
  `~/.config/tmux`, `~/.config/herdr`, and `~/.tmux.conf` straight at this repo,
  so editing a file here edits your live config with no rebuild. You only run
  `./install.sh` when you change something that isn't a symlinked file, like a
  package list or a shell setting.
- **One idempotent script.** There is a single `install.sh`. Run it to set a
  machine up, and run it again any time to apply changes. Every step is guarded
  (nix install, repo symlink, TPM clone, login shell) so re-running is a no-op
  where nothing changed - the same command works on a fresh box and on day 200.

## Setup and daily use (Linux)

From a bare clone:

```sh
git clone https://github.com/knowttl/dotfiles.git
cd dotfiles
```

Before the first run, open the config and change the values in
[Make it yours](#make-it-yours) (username and home path at minimum).
Then, now and every time after:

```sh
./install.sh
```

(There's also a `rebuild` shell alias that runs the same script.)

At the end, the installer runs `npm audit fix` for Pi's npm extension dependencies to apply compatible security updates.
It does not use `--force`; unresolved vulnerabilities or audit errors are reported without failing setup.
Global npm CLIs are updated during installation, but npm audit does not support global installs.

Run `./install.sh --opencode` to also install or update OpenCode and its herdr integration.
Without this flag, existing OpenCode installations are left alone, including with `--update` or `--force`.

On a server, run `./install.sh --server` instead.
It skips Nix and everything else below, installs basic admin tools through apt, dnf, yum, zypper, pacman, or apk (tmux, vim, htop, ncdu, tree, curl, wget, rsync, jq, ripgrep, fd, fzf, git, less, lsof, mtr, iperf3, dig), and applies the [minimal tmux config](minimal-tmux/README.md).
It needs sudo unless run as root.

Run `./install.sh --update` to update all flake inputs.
After a successful update, the installer asks whether to commit and push the
resulting `flake.lock` change.
The default is no, and automatic publishing is skipped when `flake.lock` had
pre-existing changes or the installer is running non-interactively.

On a fresh machine `install.sh`, in order:

1. Installs [Determinate Nix](https://install.determinate.systems) if missing
   (distro-agnostic installer).
2. Symlinks this repo to `~/.dotfiles` (the `mkOutOfStoreSymlink` paths in
   `home.nix` resolve through here, so it must exist before the build).
3. Clones TPM (tmux plugin manager) into `~/.tmux/plugins/tpm` if missing.
4. Runs `home-manager switch` (from the flake on first run, via the installed
   CLI after that).
5. Best-effort sets the nix `zsh` as your login shell (`/etc/shells` + `chsh`)
   if it isn't already. Skipped gracefully if it can't; the manual command is
   printed. For directory (SSSD/AD) accounts, which `chsh` can't change, it
   instead appends an interactive-only `exec zsh` hand-off to `~/.bash_profile`.

On later runs the guarded steps are skipped and it just re-applies the config.
Open a new terminal after the first run so zsh and the new PATH take effect.

### Validate without applying

Once Nix is installed you can check the config builds without touching your
system:

```sh
nix flake check
nix build --impure .#homeConfigurations.default.activationPackage --dry-run
```

## Make it yours

- **Username and home path** are taken from `$USER` / `$HOME` at switch time
  (`home.nix` reads them via `builtins.getEnv`, which is why `install.sh`
  passes `--impure`).
  Nothing to edit for a different user or host.
- **Git identity** in `home.nix` (`knowttl` / `knowttl42@gmail.com`).
- **Agent policy** `home/AGENTS.md` is symlinked to Claude, Codex, Pi, OpenCode,
  and Antigravity. Edit it to your own preferences.
- **CPU architecture** `system` in `flake.nix` - `x86_64-linux` by default;
  use `aarch64-linux` on ARM.

### About the coding-agent packages

`install.sh` installs Claude Code, Codex, and Pi through their native installers so they can track upstream releases.
OpenCode uses its native installer only when `--opencode` is specified.

### Telemetry

`install.sh` exports the supported telemetry opt-outs in `home/telemetry.env` before running installers or tools.
Home Manager loads the same settings for future shell sessions and the no-mistakes systemd service, including after tool updates.
These cover no-mistakes, Lavish, Pi, Claude Code, the Skills CLI, Chrome DevTools MCP, and the documented Determinate Nix client and installer controls.
When Determinate Nixd is installed, the installer also writes a root-owned systemd drop-in for `nix-daemon.service` and restarts the service if the opt-outs changed.
That step requires sudo unless running as root and happens before any Nix package downloads.
The installer also disables Codex analytics, feedback, and OpenTelemetry exports through Codex's config writer, preserving unrelated settings.
Tools without an applicable telemetry control keep their existing behavior.
After applying these changes, open a new terminal and restart already-running tools to pick up the opt-outs.

### Pi authentication

`install.sh` disables the `pi-background-tasks` Anthropic attribution override, which requires subscription OAuth and rejects API keys before sending a request.
Pi uses its normal Anthropic authentication, while the package's other extensions remain enabled.
The package's own Anthropic background agents still require subscription OAuth.
Restart Pi after running the installer to apply the change.

### Pi context management

`install.sh` installs `billion-context` as Pi's sole automatic context manager.
Start Pi normally; the extension starts a loopback proxy without changing provider URLs or credentials.
After sending a message, use `/acp` to check compression status and `/acp-cache` to inspect cache usage.
Compression folds older messages into summaries; it does not enlarge the model's actual context window.

Settings live in `home/.config/billion-context/billion-context.json`, exposed through Home Manager at `~/.config/billion-context/billion-context.json`.
`autoUpdate: false` and `advisoryCheck: false` disable background package updates and advisory checks so `install.sh` manages package updates.
Disabling advisory checks also disables upstream warnings about known broken releases.
Billion Context's built-in subagents are disabled because this setup keeps `pi-subagents`.
Do not install another automatic compaction extension alongside it.
Original context and summaries persist locally under `~/.local/share/billion-context/sessions/`; treat that directory as sensitive session data.
Restart Pi after installing or updating the extension.

#### Patched build

Billion Context releases up to 0.1.212 can corrupt signed thinking blocks after a fold, so Anthropic then rejects every request with a 400 "thinking blocks in the latest assistant message cannot be modified" ([issue #4885](https://github.com/ranxianglei/billion-context/issues/4885)).
The fix is in the unmerged [PR #4898](https://github.com/ranxianglei/billion-context/pull/4898), so `install.sh` carries it as `patches/billion-context-4898.patch`.
On Linux the installer clones the latest release into a staging directory under `${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles/billion-context`, applies the patch, builds it, and installs that checkout as a local Pi package instead of `npm:billion-context`.
Release lookup uses the public npm registry and does not require GitHub authentication.
If the release already contains the fix, the installer uses `npm:billion-context` and says so.
If the patch does not apply to the latest release, the installer warns and installs `npm:billion-context` instead.
If release lookup, cloning, or building fails, the installer warns and keeps an existing local billion-context installation unchanged, or falls back to `npm:billion-context` on a fresh host.
A preparation failure never aborts the rest of `install.sh`.
Builds use separate staging directories, so preparation and failure cleanup leave the installed checkout untouched.
The result is cached per release tag and patch content, so repeat runs skip the clone and build.
The installer rewrites the `packages` list in `home/.pi/agent/settings.json` to match, which leaves that tracked file modified.
Once an upstream release contains #4898, remove the vendored patch and the local-build machinery in `install.sh`, restore `npm:billion-context` in `PI_PACKAGES`, and retain source pruning so existing local installations migrate back to npm.
Restart Pi sessions afterwards, and start new sessions for conversations that already hit the 400, because folds saved earlier stay broken.

### Neovim toolchain

The Neovim config is based on kickstart.nvim and keeps **Mason** to manage LSP
servers and formatters (pyright, lua_ls, clangd, stylua, ...) from inside the
editor. Nix's job is only to provide the tools those depend on, so Mason and the
plugins have a working environment:

- `gcc` + `gnumake` - treesitter compiles parsers on first launch; fzf-native
  builds with `make`
- `nodejs` - runtime for node-based servers Mason installs (e.g. pyright)
- `unzip` - Mason unpacks some release archives with it
- `ripgrep` + `fd` - telescope live-grep and file finding

Manage language servers with `:Mason` inside Neovim as usual. Note Mason
installs dynamically-linked prebuilt binaries, so it works on glibc distros
(Ubuntu, Fedora, Arch, ...) but not on NixOS - there you'd switch those servers
to Nix packages instead.

## Windows

For a WSL setup, wezterm runs on the Windows host and reads its config from the
Windows home directory. That side is installed with PowerShell:

```powershell
.\install.ps1
```

It symlinks the shared `home/.config/wezterm/wezterm.lua` (and the background
image, herdr config, and global `home/AGENTS.md` for `~/AGENTS.md`, Claude,
Codex, Pi, OpenCode, and Antigravity) into the Windows home dir, and skips
Linux-only files like `.tmux.conf`. Windows may require Developer Mode or an
elevated shell for symlinks; the installer falls back to hard links otherwise.

It also merges WezTerm-matching tab keybindings from
`home/.config/windows-terminal/keybindings.json` into any found Windows Terminal
`settings.json` (Store, Preview, and unpackaged paths).
Open Windows Terminal once first so `settings.json` exists, then re-run the
installer. `node` is required for that merge because Terminal settings may be
JSONC.

## Notes

- The first time you launch `nvim`, it bootstraps
  [lazy.nvim](https://github.com/folke/lazy.nvim) by cloning plugins from
  GitHub. That needs network access once; after that it's offline.
- After bootstrap, start tmux and press `prefix + I` to install the tmux
  plugins declared in `.tmux.conf` via TPM.
- Do not commit secrets or machine-specific credentials to this repository.
