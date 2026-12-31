{
  config,
  lab,
  ...
}: {
  # Takes mail from our own hosts and hands it to StartMail. An app password can read our mail too,
  # so only this host has it.
  services.postfix = {
    enable = true;

    # Our services give their own name. Anything else, like kanto's reports, only has an address.
    enableHeaderChecks = true;
    headerChecks = [
      {
        pattern = "/^From: *<?[^<>\" ]+@[^<>\" ]+>? *$/";
        action = "REPLACE From: Professor Oak <admin@althyria.dev>";
      }
    ];

    settings.main = {
      myhostname = "route7.home.arpa";
      mydestination = ["localhost"];
      mynetworks = ["127.0.0.0/8" lab.subnets.lab];

      relayhost = ["[smtp.startmail.com]:465"];
      smtp_tls_wrappermode = true;
      smtp_tls_security_level = "secure"; # Only give the password to the real one
      smtp_sasl_auth_enable = true;
      smtp_sasl_security_options = "noanonymous";
      smtp_sasl_password_maps = ["texthash:${config.age.secrets.mail-login.path}"];

      # StartMail only takes mail from an address of ours. The name in front of it stays.
      local_header_rewrite_clients = ["permit_mynetworks"];
      sender_canonical_maps = ["static:admin@althyria.dev"];

      # We only write to ourselves, so nobody can send spam in our name.
      smtpd_relay_restrictions = [
        "check_recipient_access inline:{althyria.dev=OK, 0x3b.sh=OK}"
        "reject"
      ];
    };
  };

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${lab.subnets.lab} --dport 25 -j nixos-fw-accept
  '';
}
