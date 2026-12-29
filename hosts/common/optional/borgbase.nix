{...}: {
  # Trust BorgBase up front, so the first backup of a fresh host isn't refused.
  programs.ssh.knownHosts."*.repo.borgbase.com".publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMS3185JdDy7ffnr0nLWqVy8FaAQeVh1QYUSiNpW5ESq";
}
