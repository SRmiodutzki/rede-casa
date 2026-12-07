# RB3011 (RouterOS 7) - lado de casa do tunel. SEM SEGREDOS: troque os <...>.
/ppp profile add name=casa2 local-address=10.98.0.1 remote-address=10.98.0.2 use-encryption=required change-tcp-mss=yes only-one=yes comment="CASA2: tunel casa da mae"
/ppp secret add name=casa2 password="<SENHA_PPP>" service=l2tp profile=casa2 routes="192.168.30.0/24 10.98.0.2 1" comment="CASA2: RB750 casa da mae"
/interface l2tp-server add name=l2tp-casa2 user=casa2 comment="CASA2: tunel casa da mae"
/interface l2tp-server server set enabled=yes use-ipsec=required ipsec-secret="<SEGREDO_IPSEC>" authentication=mschap2 default-profile=casa2 max-mtu=1400 max-mru=1400
/ip firewall filter add chain=input action=accept protocol=udp dst-port=500,4500 comment="CASA2: IPsec do tunel L2TP" place-before=[find comment="FW: bloquear acesso ao roteador vindo de fora"]
/ip firewall filter add chain=input action=accept protocol=ipsec-esp comment="CASA2: IPsec ESP" place-before=[find comment="FW: bloquear acesso ao roteador vindo de fora"]
/ip firewall filter add chain=input action=accept protocol=udp dst-port=1701 ipsec-policy=in,ipsec comment="CASA2: L2TP so dentro do IPsec" place-before=[find comment="FW: bloquear acesso ao roteador vindo de fora"]
/ip firewall filter add chain=forward action=drop connection-state=new in-interface=l2tp-casa2 comment="CASA2: casa da mae nao abre conexao para ca" place-before=[find comment="FW: fasttrack"]

# --- EoIP para a RB750 aparecer no Winbox (LAN, PVID 1) ---
/interface bridge set BRIDGE_LAN admin-mac=<MAC_DA_BRIDGE> auto-mac=no
/interface eoip add name=eoip-mae local-address=10.98.0.1 remote-address=10.98.0.2 tunnel-id=3 mtu=1300 dont-fragment=no keepalive=10s,10 allow-fast-path=no comment="CASA2: RB750 da mae na LAN (Winbox)"
/interface bridge port add bridge=BRIDGE_LAN interface=eoip-mae pvid=1 frame-types=admit-only-untagged-and-priority-tagged hw=no comment="CASA2: RB750 da mae"
/ip firewall filter add chain=input action=accept protocol=gre src-address=10.98.0.2 in-interface=l2tp-casa2 comment="CASA2: EoIP da mae dentro do L2TP" place-before=[find comment="FW: bloquear acesso ao roteador vindo de fora"]
/system scheduler add name=eoip-mae-seguranca start-time=startup on-event="/interface eoip disable [find name=eoip-mae]" comment="CASA2: se reiniciar, EoIP volta desligado"

# --- Neighbors pelo tunel ---
/interface list add name=DESCOBERTA include=LAN
/interface list member add list=DESCOBERTA interface=l2tp-casa2
/ip neighbor discovery-settings set discover-interface-list=DESCOBERTA
