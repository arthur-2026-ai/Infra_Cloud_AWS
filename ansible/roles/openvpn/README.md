🔑 Ce qu’il configure :


Installation des paquets nécessaires (openvpn, easy-rsa, etc.).

Initialisation de la PKI et génération :

de la CA,

du certificat serveur,

de la clé TLS (ta.key),

du CRL (liste de révocation).

Configuration de OpenVPN dans /etc/openvpn/server.conf avec des options de sécurité solides (auth SHA256, TLS 1.2 minimum...).

Activation de l’IP forwarding.

Configuration fine des règles iptables pour permettre le NAT et la communication entre l’interface tun0 (VPN) et ens3 (réseau).

Persistance des règles iptables.

Activation automatique du service OpenVPN au démarrage.

