$env.config.show_banner = false
$env.config.highlight_resolved_externals = true

# Homebrew setup
if ('/opt/homebrew' | path type) == 'dir' {
  $env.HOMEBREW_PREFIX = '/opt/homebrew'
  $env.HOMEBREW_CELLAR = '/opt/homebrew/Cellar'
  $env.HOMEBREW_REPOSITORY = '/opt/homebrew'
  $env.PATH = $env.PATH? | prepend [
    '/opt/homebrew/bin'
    '/opt/homebrew/sbin'
  ]
  $env.MANPATH = $env.MANPATH? | prepend '/opt/homebrew/share/man'
  $env.INFOPATH = $env.INFOPATH? | prepend '/opt/homebrew/share/info'
}

# Nix and Home Manager setup
if ('/nix' | path exists) {
    $env.PATH = $env.PATH | prepend [
        ($nu.home-dir | path join '.nix-profile/bin')
        ($nu.home-dir | path join '.local/state/nix/profiles/profile/bin')
        $"/etc/profiles/per-user/($env.USER)/bin"
        '/nix/var/nix/profiles/default/bin'
    ] | uniq
}

# User-installed tools (claude, codex, etc.)
$env.PATH = $env.PATH | prepend ($nu.home-dir | path join '.local/bin') | uniq

# Ensure we can use the terminal for GPG signing
if (is-terminal --stdin) {
  $env.GPG_TTY = (tty)
}

