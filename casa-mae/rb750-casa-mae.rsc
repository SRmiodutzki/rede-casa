# RB750 (RouterOS 6.49) - casa da mae. Gerado em 2026-12-06. SEM SEGREDOS: troque os <...>.
# Base: reset sem configuracao padrao, acesso inicial por 192.168.88.1 na ether2.

/system identity set name=CASA-MAE
/system clock set time-zone-name=America/Sao_Paulo
/system ntp client set enabled=yes server-dns-names=a.st1.ntp.br,b.st1.ntp.br
/interface bridge add name=bridge-lan comment="LAN casa da mae (cameras)"
/interface bridge port add bridge=bridge-lan interface=ether2
/interface bridge port add bridge=bridge-lan interface=ether3
/interface bridge port add bridge=bridge-lan interface=ether4
/interface bridge port add bridge=bridge-lan interface=ether5
/ip address set [find address="192.168.88.1/24"] interface=bridge-lan comment="TEMP acesso inicial"
/ip address add address=192.168.30.1/24 interface=bridge-lan comment="LAN casa da mae"
/ip pool add name=pool-lan ranges=192.168.30.100-192.168.30.200
/ip dhcp-server add name=dhcp-lan interface=bridge-lan address-pool=pool-lan lease-time=1d disabled=no
/ip dhcp-server network add address=192.168.30.0/24 gateway=192.168.30.1 dns-server=192.168.30.1
/ip dns set allow-remote-requests=yes servers=1.1.1.1,8.8.8.8
/interface list add name=WAN
/interface list add name=LAN
/interface pppoe-client add name=pppoe-out1 interface=ether1 add-default-route=yes default-route-distance=1 use-peer-dns=no disabled=yes comment="PREENCHER usuario e senha da operadora e habilitar"
/ip dhcp-client add interface=ether1 add-default-route=yes default-route-distance=5 use-peer-dns=no disabled=no comment="internet se o modem da operadora for roteador"
/interface l2tp-client add name=l2tp-casa connect-to=<DDNS_DA_CASA> user=casa2 password="<SENHA_PPP>" use-ipsec=yes ipsec-secret="<SEGREDO_IPSEC>" allow=mschap2 add-default-route=no max-mtu=1400 max-mru=1400 keepalive-timeout=30 disabled=no comment="Tunel para casa (RB3011)"
/interface list member add list=LAN interface=bridge-lan
/interface list member add list=LAN interface=l2tp-casa
/interface list member add list=WAN interface=ether1
/interface list member add list=WAN interface=pppoe-out1
/ip route add dst-address=192.168.10.0/24 gateway=l2tp-casa comment="casa: LAN"
/ip route add dst-address=192.168.20.0/24 gateway=l2tp-casa comment="casa: Wi-Fi"
/ip route add dst-address=10.9.0.0/24 gateway=l2tp-casa comment="casa: VPN WireGuard"
/ip firewall filter add chain=input action=accept connection-state=established,related comment="aceitar estabelecidas"
/ip firewall filter add chain=input action=drop connection-state=invalid comment="descartar invalidas"
/ip firewall filter add chain=input action=accept protocol=icmp comment="aceitar ping"
/ip firewall filter add chain=input action=accept in-interface-list=LAN comment="aceitar da LAN e do tunel"
/ip firewall filter add chain=input action=drop comment="bloquear o resto (internet)"
/ip firewall filter add chain=forward action=accept connection-state=established,related comment="aceitar estabelecidas"
/ip firewall filter add chain=forward action=drop connection-state=invalid comment="descartar invalidas"
/ip firewall filter add chain=forward action=drop connection-state=new connection-nat-state=!dstnat in-interface-list=WAN comment="bloquear entrada da internet"
/ip firewall nat add chain=srcnat action=masquerade out-interface-list=WAN comment="NAT internet"
/ip service disable telnet,ftp,www,www-ssl,api-ssl
/ip service set [find] address=192.168.30.0/24,192.168.88.0/24,192.168.10.0/24,192.168.20.0/24,10.9.0.0/24,10.98.0.0/30
/tool mac-server set allowed-interface-list=LAN
/tool mac-server mac-winbox set allowed-interface-list=LAN
/ip neighbor discovery-settings set discover-interface-list=LAN
/ip dns static add name=router.lan address=192.168.30.1

# --- Rede das cameras nas portas 2 e 3 ---
/interface bridge add name=bridge-cam comment="CAMERAS: portas 2 e 3 (AP Wi-Fi das cameras)"
/interface bridge port set [find interface=ether2] bridge=bridge-cam
/interface bridge port set [find interface=ether3] bridge=bridge-cam
/ip address add address=192.168.31.1/24 interface=bridge-cam comment="CAMERAS"
/ip pool add name=pool-cam ranges=192.168.31.100-192.168.31.200
/ip dhcp-server add name=dhcp-cam interface=bridge-cam address-pool=pool-cam lease-time=1d disabled=no
/ip dhcp-server network add address=192.168.31.0/24 gateway=192.168.31.1 dns-server=192.168.31.1
/interface list add name=CAM
/interface list member add list=CAM interface=bridge-cam
/ip firewall filter add chain=input action=accept protocol=udp dst-port=53,67 in-interface-list=CAM comment="CAMERAS: DNS e DHCP" place-before=[find comment="bloquear o resto (internet)"]
/ip firewall filter add chain=input action=accept protocol=tcp dst-port=53 in-interface-list=CAM comment="CAMERAS: DNS tcp" place-before=[find comment="bloquear o resto (internet)"]
/ip firewall filter add chain=forward action=drop connection-state=new in-interface-list=CAM out-interface-list=LAN comment="CAMERAS: nao entram na LAN nem no tunel" place-before=[find comment="bloquear entrada da internet"]
/ip service set [find] address=192.168.30.0/24,192.168.88.0/24,192.168.10.0/24,192.168.20.0/24,10.9.0.0/24,10.98.0.0/30

# --- Remover IP temporario e apontar o tunel para o DDNS da MikroTik da casa ---
/ip address remove [find comment="TEMP acesso inicial"]
/interface l2tp-client set l2tp-casa connect-to=<DDNS_DA_CASA>

# --- EoIP dentro do tunel: aparece no Winbox (Neighbors) da rede de cabo de casa ---
/interface eoip add name=eoip-casa local-address=10.98.0.2 remote-address=10.98.0.1 tunnel-id=3 mtu=1300 dont-fragment=no keepalive=10s,10 allow-fast-path=no comment="Rede de cabo de casa (aparece no Winbox)"
/interface list member add list=LAN interface=eoip-casa
/ip address add address=192.168.10.5/24 interface=eoip-casa comment="IP na rede de cabo de casa"

# --- Usuario so por chave SSH (sem senha publicada) ---
/user add name=claude group=full address=192.168.10.0/24,192.168.20.0/24,192.168.30.0/24,10.9.0.0/24,10.98.0.0/30 comment="acesso so por chave SSH"
# /user ssh-keys import public-key-file=<arquivo.pub> user=claude   (RouterOS 6 aceita so RSA)
