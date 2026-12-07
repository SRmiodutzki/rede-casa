# 2026-12-06 19:01:28 by RouterOS 7.25.2
# software id = <REMOVIDO>
#
# model = RB3011UiAS
# serial number = <REMOVIDO>
/container config set memory-high=650.0MiB registry-url=https://registry-1.docker.io tmpdir=/usb1-part1/pull
/container envs add key=TZ list=gpon-env value=<-03>3
/container envs add key=NTFY_AUTH_DEFAULT_ACCESS list=ntfy value=deny-all
/container envs add key=NTFY_AUTH_FILE list=ntfy value=/var/lib/ntfy/user.db
/container envs add key=NTFY_AUTH_USERS list=ntfy value="<REMOVIDO>"
/container envs add key=NTFY_BASE_URL list=ntfy value=http://172.20.0.5
/container envs add key=NTFY_CACHE_FILE list=ntfy value=/var/lib/ntfy/cache.db
/container envs add key=NTFY_LISTEN_HTTP list=ntfy value=:80
/container envs add key=TZ list=ntfy value=America/Sao_Paulo
/container mounts add dst=/opt/adguardhome/work list=adguard-data src=/usb1-part1/adguard/work
/container mounts add dst=/opt/adguardhome/conf list=adguard-data src=/usb1-part1/adguard/conf
/container mounts add dst=/app list=gpon-app src=/usb1-part1/gpon-app
/container mounts add dst=/var/lib/ntfy list=ntfy-data src=/usb1-part1/ntfy
/interface list add comment=defconf name=WAN
/interface list add comment=defconf name=LAN
/interface list add name=LISTA_WIFI
/interface list add comment="neighbors: LAN + tunel da mae" include=LAN name=DESCOBERTA
/ip neighbor discovery-settings set discover-interface-list=DESCOBERTA
/interface detect-internet set detect-interface-list=all
/interface wireless security-profiles set [ find default=yes ] supplicant-identity=MikroTik
/ip cloud set ddns-enabled=yes
/ip dhcp-server network add address=192.168.10.0/24 dns-server=192.168.10.1 gateway=192.168.10.1
/ip dhcp-server network add address=192.168.20.0/24 dns-server=192.168.20.1 gateway=192.168.20.1
/ip dhcp-server network add address=192.168.40.0/24 comment=PORTA5 dns-server=1.1.1.1,8.8.8.8 gateway=192.168.40.1
/ip firewall address-list add address=192.168.10.231 comment="Mac mini cabo" list=ADMIN
/ip firewall address-list add address=192.168.20.231 comment="Mac mini Wi-Fi (Sonoma)" list=ADMIN
/ip firewall address-list add address=192.168.20.232 comment="Mac mini Wi-Fi (Monterey)" list=ADMIN
/ip firewall address-list add address=192.168.20.245 comment="Notebook Acer (Wi-Fi)" list=ADMIN
/ip firewall address-list add address=10.9.0.4 comment="Notebook VPN (notebook-Dono)" list=ADMIN
/ip firewall address-list add address=192.168.10.250 comment="Pi - Zabbix coleta dados da RB (nao e admin humano)" list=ADMIN
/ip kid-control add fri=0s-1d mon=0s-1d name=monitor sat=0s-1d sun=0s-1d thu=0s-1d tue=0s-1d wed=0s-1d
/ip kid-control device add mac-address=A4:63:A1:XX:XX:XX name=PC-Dono user=monitor
/ip kid-control device add mac-address=44:72:AC:XX:XX:XX name=Camera-dono user=monitor
/ip kid-control device add mac-address=FA:22:5B:XX:XX:XX name=moto-g14 user=monitor
/ip kid-control device add mac-address=A8:20:66:XX:XX:XX name=Mac-mini user=monitor
/ip kid-control device add mac-address=80:2D:1A:XX:XX:XX name=Mesh-ZTE user=monitor
/ip pool add name=pool_lan ranges=192.168.10.50-192.168.10.250
/ip pool add name=vpn-pool ranges=10.9.0.2-10.9.0.254
/ip pool add name=pool_wifi ranges=192.168.20.50-192.168.20.249
/ip pool add name=pool_porta5 ranges=192.168.40.10-192.168.40.50
/ip ssh set host-key-type=rsa known-hosts-validation=no strong-crypto=yes
/ip service set ftp disabled=yes
/ip service set ssh available-from=192.168.10.0/24,10.9.0.0/24,192.168.20.245/32,192.168.20.232/32
/ip service set telnet disabled=yes
/ip service set www available-from=192.168.10.0/24,10.9.0.0/24,192.168.20.245/32,192.168.20.232/32
/ip service set winbox available-from=192.168.10.0/24,10.9.0.0/24,192.168.20.245/32,192.168.20.232/32
/ip service set api disabled=yes
/lcd set backlight-timeout=never default-screen=informative-slideshow read-only-mode=yes
/ppp profile add change-tcp-mss=yes comment="CASA2: tunel casa da mae" local-address=10.98.0.1 name=casa2 only-one=yes remote-address=10.98.0.2 use-encryption=required
/interface bridge add comment=<DOMINIO_APP> name=APP
/interface bridge add admin-mac=6C:3B:6B:XX:XX:XX auto-mac=no comment="Rede interna casa" name=BRIDGE_LAN vlan-filtering=yes
/interface bridge add comment="CASA2: porta 5 = rede da outra casa" name=BR_CASA2 protocol-mode=none
/interface ethernet set [ find default-name=ether5 ] comment="LAN cabo - RB750 (vai para outra casa)" l2mtu=1596 name=LAN_5
/interface ethernet set [ find default-name=ether3 ] comment="LAN cabo - Raspberry Pi (192.168.10.250)" l2mtu=1596 name=MAC
/interface ethernet set [ find default-name=ether1 ] comment="WAN - Fibra Unifique (ONU ZTE F6600P)" l2mtu=1596 name=WAN_UNIFIQUE
/interface ethernet set [ find default-name=ether2 ] comment="Mesh ZTE H3601P - Wi-Fi VLAN20" l2mtu=1596 name=WIFI
/interface ethernet set [ find default-name=ether4 ] comment="LAN cabo - Mac mini" l2mtu=1596
/interface ethernet set [ find default-name=ether6 ] comment="LAN cabo - livre" disabled=yes l2mtu=1596
/interface ethernet set [ find default-name=ether7 ] comment="LAN cabo - livre" disabled=yes l2mtu=1596
/interface ethernet set [ find default-name=ether8 ] comment="LAN cabo - livre" disabled=yes l2mtu=1596
/interface ethernet set [ find default-name=ether9 ] comment="LAN cabo - livre" disabled=yes l2mtu=1596
/interface ethernet set [ find default-name=ether10 ] comment="LAN cabo - livre" disabled=yes l2mtu=1596 poe-out=off
/interface ethernet set [ find default-name=sfp1 ] disabled=yes
/interface l2tp-server add comment="CASA2: tunel casa da mae" name=l2tp-casa2 user=casa2
/interface pppoe-client add add-default-route=yes allow=pap,chap comment=PPPoE_UNIFIQUE_RB disabled=no interface=WAN_UNIFIQUE max-mru=1492 max-mtu=1492 name=LINK_UNIFIQUE user=<USUARIO_PPPOE>
/interface eoip add comment="CASA2: L2 da outra casa" local-address=10.99.0.1 mac-address=FE:6D:57:XX:XX:XX mtu=1500 name=eoip-casa2 remote-address=10.99.0.2 tunnel-id=2
/interface eoip add allow-fast-path=no comment="CASA2: RB750 da mae na LAN (Winbox)" local-address=10.98.0.1 mac-address=FE:E7:83:XX:XX:XX mtu=1300 name=eoip-mae remote-address=10.98.0.2 tunnel-id=3
/interface veth add address=172.20.0.3/24 container-mac-address=20:BD:CF:XX:XX:XX dhcp=no gateway=172.20.0.1 gateway6="" mac-address=20:BD:CF:XX:XX:XX name=veth-adguard
/interface veth add address=172.20.0.50/24 comment="Controle GPON - <DOMINIO_APP>" container-mac-address=14:9F:19:XX:XX:XX dhcp=no gateway=172.20.0.1 gateway6="" mac-address=14:9F:19:XX:XX:XX name=veth-gpon
/interface veth add address=172.20.0.5/24 container-mac-address=62:FB:19:XX:XX:XX dhcp=no gateway=172.20.0.1 gateway6="" mac-address=62:FB:19:XX:XX:XX name=veth-ntfy
/interface wireguard add comment="CASA2: tunel com a outra casa" listen-port=50001 mtu=1420 name=wg-casa2
/interface wireguard add listen-port=50000 mtu=1420 name=wireguard-native
/interface vlan add comment="VLAN Wi-Fi" interface=BRIDGE_LAN name=VLAN20_WIFI vlan-id=20
/container add comment=adguard interface=veth-adguard layer-dir="" logging=yes memory-max=450.0MiB mountlists=adguard-data name=adguardhome:latest remote-image=adguard/adguardhome:latest restart-policy=on-failure root-dir=/usb1-part1/adguard-root
/container
# could not create root directory /usb1-part1/ntfy-root, filesystem not mounted?
add cmd=serve comment=ntfy envlists=ntfy interface=veth-ntfy layer-dir="" logging=yes memory-max=80.0MiB mountlists=ntfy-data name=ntfy:v2.32.0 remote-image=binwiederhier/ntfy:v2.32.0 restart-policy=on-failure root-dir=/usb1-part1/ntfy-root start-on-boot=yes
/container add cmd=/app/start.sh comment="Controle GPON" entrypoint=/bin/sh envlists=gpon-env interface=veth-gpon layer-dir="" logging=yes mountlists=gpon-app name=node:22-bookworm-slim-2 remote-image=node:22-bookworm-slim root-dir=/usb1-part1/gpon-root
/disk set usb1 media-interface=BRIDGE_LAN media-sharing=yes smb-sharing=yes
/disk
# mount failed: I/O error
add media-interface=BRIDGE_LAN parent=usb1 partition-number=1 partition-offset=512 partition-size=4026531328 type=partition
/disk settings set auto-media-interface=BRIDGE_LAN auto-media-sharing=yes auto-smb-sharing=yes
/interface l2tp-server server set authentication=mschap2 default-profile=casa2 enabled=yes max-mru=1400 max-mtu=1400 use-ipsec=required
/interface list member add interface=BRIDGE_LAN list=LAN
/interface list member add interface=LINK_UNIFIQUE list=WAN
/interface list member add interface=wireguard-native list=LAN
/interface list member add interface=VLAN20_WIFI list=LISTA_WIFI
/interface list member add comment="porta fibra" interface=WAN_UNIFIQUE list=WAN
/interface list member add interface=l2tp-casa2 list=DESCOBERTA
/interface wireguard peers add allowed-address=10.9.0.2/32 client-address=10.9.0.2/32 client-allowed-address=10.9.0.0/24,192.168.10.0/24,192.168.20.0/24,172.20.0.0/24,192.168.199.0/24 client-endpoint=<DDNS_MIKROTIK> client-keepalive=25s !client-listen-port comment="Celular Dono - acesso remoto" interface=wireguard-native name=celular-Dono persistent-keepalive=25s public-key="<CHAVE_REMOVIDA>"
/interface wireguard peers add allowed-address=10.9.0.3/32 client-address=10.9.0.3/32 client-allowed-address=192.168.10.250/32 client-endpoint=<DDNS_MIKROTIK> client-keepalive=25s !client-listen-port comment="Celular trabalho Dono - so GPS (Pi:8085)" interface=wireguard-native name=celular-trabalho persistent-keepalive=25s public-key="<CHAVE_REMOVIDA>"
/interface wireguard peers add allowed-address=10.9.0.4/32 client-address=10.9.0.4/32 client-allowed-address=10.9.0.0/24,192.168.10.0/24,192.168.20.0/24,172.20.0.0/24,192.168.199.0/24 client-endpoint=<DDNS_MIKROTIK> client-keepalive=25s !client-listen-port comment="Notebook Dono - acesso remoto (SSH Mac, rede)" interface=wireguard-native name=notebook-Dono persistent-keepalive=25s public-key="<CHAVE_REMOVIDA>"
/interface wireguard peers add allowed-address=10.9.0.5/32 client-address=10.9.0.5/32 client-allowed-address=192.168.10.250/32 client-endpoint=<DDNS_MIKROTIK> client-keepalive=25s !client-listen-port comment="usuario-gps-1 - so GPS (Pi:8085)" interface=wireguard-native name=usuario-gps-1-gps persistent-keepalive=25s public-key="<CHAVE_REMOVIDA>"
/interface wireguard peers add allowed-address=10.9.0.6/32 client-address=10.9.0.6/32 client-allowed-address=192.168.10.250/32 client-endpoint=<DDNS_MIKROTIK> client-keepalive=25s !client-listen-port comment="usuario-gps-2 - so GPS (Pi:8085)" interface=wireguard-native name=usuario-gps-2-gps persistent-keepalive=25s public-key="<CHAVE_REMOVIDA>"
/interface wireguard peers add allowed-address=10.99.0.2/32 !client-listen-port comment="CASA2: RB da outra casa" interface=wg-casa2 name=outra-casa public-key="<CHAVE_REMOVIDA>"
/ip address add address=192.168.10.1/24 comment="GATEWAY WIFI" interface=BRIDGE_LAN network=192.168.10.0
/ip address add address=10.9.0.1/24 comment="Rede VPN Nativa RB" interface=wireguard-native network=10.9.0.0
/ip address add address=172.20.0.1/24 comment=<DOMINIO_APP> interface=APP network=172.20.0.0
/ip address add address=192.168.20.1/24 comment="GATEWAY VLAN20 WIFI" interface=VLAN20_WIFI network=192.168.20.0
/ip address add address=192.168.199.250/24 comment="Acesso ONU" interface=WAN_UNIFIQUE network=192.168.199.0
/ip address add address=192.168.20.250/24 comment="Atalho Wi-Fi para Zabbix/Pi (192.168.10.250)" interface=VLAN20_WIFI network=192.168.20.0
/ip address add address=10.99.0.1/30 comment="CASA2: ponta casa" interface=wg-casa2 network=10.99.0.0
/ip address add address=192.168.40.1/24 comment="PORTA5: rede separada (teste internet da RB750)" interface=LAN_5 network=192.168.40.0
/ip dhcp-server add address-pool=pool_lan interface=BRIDGE_LAN lease-time=12h name=DHCP_LAN
/ip dhcp-server add address-pool=pool_wifi interface=VLAN20_WIFI lease-time=12h name=DHCP_WIFI
/ip dhcp-server add address-pool=pool_porta5 interface=LAN_5 lease-time=12h name=DHCP_PORTA5
/ip dhcp-server lease add address=192.168.10.231 client-id=<REMOVIDO> mac-address=A8:20:66:XX:XX:XX server=DHCP_LAN
/ip dhcp-server lease add address=192.168.10.245 client-id=<REMOVIDO> mac-address=A4:63:A1:XX:XX:XX server=DHCP_LAN
/ip dhcp-server lease add address=192.168.20.245 comment="PC Dono" mac-address=A4:63:A1:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.231 comment=Mac-mini mac-address=A8:20:66:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.2 comment="Camera/DVR XMEye" mac-address=44:72:AC:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.3 comment="Mesh ZTE AX3000" mac-address=80:2D:1A:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.232 client-id=<REMOVIDO> comment="Mac-mini Wi-Fi (Monterey)" mac-address=7C:D1:C3:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.234 client-id=<REMOVIDO> comment="Fixo via Zabbix: Galaxy-A17" mac-address=5A:6B:44:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.242 client-id=<REMOVIDO> comment="Fixo via Zabbix: moto-g14" mac-address=FA:22:5B:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.10.250 client-id=<REMOVIDO> comment="Raspberry Pi (gravador/Zabbix)" mac-address=B8:27:EB:XX:XX:XX server=DHCP_LAN
/ip dhcp-server lease add address=192.168.20.228 client-id=<REMOVIDO> comment="Fixo via Zabbix: Redmi-12-5G" mac-address=7E:DE:3F:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.230 client-id=<REMOVIDO> comment="Fixo via Zabbix: Galaxy-A17" mac-address=82:D5:C5:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.227 client-id=<REMOVIDO> comment="Fixo via Zabbix: iPhone" mac-address=3E:8D:5F:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.20.222 client-id=<REMOVIDO> mac-address=48:8F:4C:XX:XX:XX server=DHCP_WIFI
/ip dhcp-server lease add address=192.168.10.5 comment="RESERVADO: RB750 da mae (IP fixo no EoIP)" disabled=yes mac-address=02:00:00:XX:XX:XX
/ip dns set allow-remote-requests=yes cache-size=4096KiB servers=192.168.10.250
/ip firewall filter add action=accept chain=forward comment="Permitir trfego VPN Nativa" src-address=10.9.0.0/24
/ip firewall filter add action=drop chain=forward comment="ADMIN: so Mac e notebook no Zabbix/SSH do Pi" connection-state=new dst-address=192.168.10.250 dst-port=22,80 protocol=tcp src-address-list=!ADMIN
/ip firewall filter add action=drop chain=forward comment="PAINEL: aparelho sem internet (lista SEM_INTERNET)" out-interface-list=WAN src-address-list=SEM_INTERNET
/ip firewall filter add action=drop chain=forward comment="ADMIN: so Mac e notebook no painel AdGuard" connection-state=new dst-address=172.20.0.3 dst-port=80,443,3000 protocol=tcp src-address-list=!ADMIN
/ip firewall filter add action=accept chain=input comment="FW: aceitar estabelecidas" connection-state=established,related,untracked
/ip firewall filter add action=drop chain=input comment="FW: descartar invalidas" connection-state=invalid
/ip firewall filter add action=accept chain=input comment="FW: aceitar ping" protocol=icmp
/ip firewall filter add action=accept chain=input comment="FW: aceitar WireGuard" dst-port=50000 protocol=udp
/ip firewall filter add action=accept chain=input comment="CASA2: WireGuard da outra casa" dst-port=50001 protocol=udp
/ip firewall filter add action=accept chain=input comment="CASA2: EoIP dentro do tunel" in-interface=wg-casa2 protocol=gre src-address=10.99.0.2
/ip firewall filter add action=drop chain=input comment="ADMIN: so Mac e notebook administram a RB" dst-port=21,22,23,80,443,8291,8728,8729 log=yes log-prefix=ATQ protocol=tcp src-address-list=!ADMIN
/ip firewall filter add action=accept chain=input comment="WIFI: Mac-mini acessa RB" in-interface=VLAN20_WIFI src-address=192.168.20.232
/ip firewall filter add action=accept chain=input comment="WIFI: PC acessa RB" in-interface=VLAN20_WIFI src-address=192.168.20.245
/ip firewall filter add action=accept chain=input comment="WIFI: DNS/DHCP" dst-port=53,67 in-interface-list=LISTA_WIFI protocol=udp
/ip firewall filter add action=accept chain=input comment="WIFI: DNS tcp" dst-port=53 in-interface-list=LISTA_WIFI protocol=tcp
/ip firewall filter add action=accept chain=input comment="CASA2: IPsec do tunel L2TP" dst-port=500,4500 protocol=udp
/ip firewall filter add action=accept chain=input comment="CASA2: IPsec ESP" protocol=ipsec-esp
/ip firewall filter add action=accept chain=input comment="CASA2: L2TP so dentro do IPsec" dst-port=1701 ipsec-policy=in,ipsec protocol=udp
/ip firewall filter add action=accept chain=input comment="PORTA5: DHCP" dst-port=67 in-interface=LAN_5 protocol=udp
/ip firewall filter add action=accept chain=input comment="CASA2: EoIP da mae dentro do L2TP" in-interface=l2tp-casa2 protocol=gre src-address=10.98.0.2
/ip firewall filter add action=drop chain=input comment="FW: bloquear acesso ao roteador vindo de fora" in-interface-list=!LAN log=yes log-prefix=ATQ
/ip firewall filter add action=accept chain=forward comment="WIFI: Mac-mini acessa tudo" in-interface-list=LISTA_WIFI src-address=192.168.20.232
/ip firewall filter add action=accept chain=forward comment="WIFI: PC acessa tudo" in-interface-list=LISTA_WIFI src-address=192.168.20.245
/ip firewall filter add action=accept chain=forward comment="Atalho Wi-Fi: liberar acesso ao Pi via 192.168.20.250" connection-nat-state=dstnat dst-address=192.168.10.250 in-interface-list=LISTA_WIFI
/ip firewall filter add action=drop chain=forward comment="WIFI: isolar da LAN" connection-nat-state=!dstnat connection-state=new dst-address=192.168.10.0/24 in-interface-list=LISTA_WIFI
/ip firewall filter add action=accept chain=forward comment="WIFI: acessar ntfy (avisos no celular)" dst-address=172.20.0.5 dst-port=80 in-interface-list=LISTA_WIFI protocol=tcp
/ip firewall filter add action=drop chain=forward comment="WIFI: isolar dos containers" connection-nat-state=!dstnat connection-state=new dst-address=172.20.0.0/24 in-interface-list=LISTA_WIFI
/ip firewall filter add action=accept chain=forward comment="Zabbix: Pi monitora VLAN20" dst-address=192.168.20.0/24 src-address=192.168.10.250
/ip firewall filter add action=drop chain=forward comment="WIFI: LAN nao entra no Wi-Fi" connection-state=new dst-address=192.168.20.0/24 in-interface-list=LAN
/ip firewall filter add action=drop chain=forward comment="FW: container nao inicia conexao para LAN" connection-state=new dst-address=192.168.10.0/24 in-interface=APP
/ip firewall filter add action=reject chain=forward comment="Bloqueia DNS-over-TLS (forca AdGuard)" dst-port=853 in-interface-list=LISTA_WIFI protocol=tcp reject-with=icmp-port-unreachable
/ip firewall filter add action=reject chain=forward comment="Bloqueia DNS-over-QUIC (forca AdGuard)" dst-port=853 in-interface-list=LISTA_WIFI protocol=udp reject-with=icmp-port-unreachable
/ip firewall filter add action=drop chain=forward comment="CASA2: casa da mae nao abre conexao para ca" connection-state=new in-interface=l2tp-casa2
/ip firewall filter add action=drop chain=forward comment="PORTA5: nao entra na rede de casa" connection-state=new dst-address=192.168.0.0/16 in-interface=LAN_5
/ip firewall filter add action=drop chain=forward comment="PORTA5: nao entra nos containers" connection-state=new dst-address=172.20.0.0/24 in-interface=LAN_5
/ip firewall filter add action=drop chain=forward comment="PORTA5: nao entra nas VPNs" connection-state=new dst-address=10.0.0.0/8 in-interface=LAN_5
/ip firewall filter add action=fasttrack-connection chain=forward comment="FW: fasttrack" connection-state=established,related
/ip firewall filter add action=accept chain=forward comment="FW: aceitar estabelecidas" connection-state=established,related,untracked
/ip firewall filter add action=drop chain=forward comment="FW: descartar invalidas" connection-state=invalid
/ip firewall filter add action=drop chain=forward comment="FW: bloquear entrada da internet sem port forward" connection-nat-state=!dstnat connection-state=new in-interface-list=WAN log=yes log-prefix=ATQ
/ip firewall nat add action=redirect chain=dstnat comment="DNS forcado AdGuard" dst-address-type=!local dst-port=53 in-interface-list=LAN protocol=udp src-address=!192.168.10.250 to-ports=53
/ip firewall nat add action=redirect chain=dstnat comment="DNS forcado AdGuard" dst-address-type=!local dst-port=53 in-interface-list=LAN protocol=tcp src-address=!192.168.10.250 to-ports=53
/ip firewall nat add action=redirect chain=dstnat comment="DNS forcado AdGuard" dst-address-type=!local dst-port=53 in-interface-list=LISTA_WIFI protocol=udp to-ports=53
/ip firewall nat add action=redirect chain=dstnat comment="DNS forcado AdGuard" dst-address-type=!local dst-port=53 in-interface-list=LISTA_WIFI protocol=tcp to-ports=53
/ip firewall nat add action=dst-nat chain=dstnat comment="Zabbix hairpin" dst-address-type=local dst-port=8443 protocol=tcp src-address=192.168.10.0/24 to-addresses=192.168.10.250 to-ports=80
/ip firewall nat add action=masquerade chain=srcnat out-interface=LINK_UNIFIQUE
/ip firewall nat add action=dst-nat chain=dstnat comment="GPS: OwnTracks publico (so /pub, cripto)" dst-port=8086 in-interface-list=WAN protocol=tcp to-addresses=192.168.10.250 to-ports=8086
/ip firewall nat add action=dst-nat chain=dstnat disabled=yes dst-port=443 in-interface-list=WAN protocol=tcp to-addresses=192.168.20.245 to-ports=8443
/ip firewall nat add action=dst-nat chain=dstnat comment="Controle GPON certificado" disabled=yes dst-port=80 in-interface-list=WAN protocol=tcp to-addresses=192.168.20.245 to-ports=8080
/ip firewall nat add action=dst-nat chain=dstnat comment="Zabbix externo 8443 - FECHADO 2026-11-29 (usar VPN)" disabled=yes dst-port=8443 in-interface-list=WAN protocol=tcp to-addresses=192.168.10.250 to-ports=80
/ip firewall nat add action=dst-nat chain=dstnat comment="Zabbix hairpin" dst-address-type=local dst-port=8443 in-interface-list=LAN protocol=tcp to-addresses=192.168.10.250 to-ports=80
/ip firewall nat add action=masquerade chain=srcnat comment="Zabbix hairpin" dst-address=192.168.10.250 dst-port=80 protocol=tcp src-address=192.168.10.0/24
/ip firewall nat add action=dst-nat chain=dstnat comment="Zabbix hairpin" dst-address-type=local dst-port=8443 in-interface-list=LISTA_WIFI protocol=tcp to-addresses=192.168.10.250 to-ports=80
/ip firewall nat add action=masquerade chain=srcnat comment="Zabbix hairpin" dst-address=192.168.10.250 dst-port=80 protocol=tcp src-address=192.168.20.0/24
/ip firewall nat add action=masquerade chain=srcnat comment="Acesso ONU" dst-address=192.168.199.0/24 out-interface=WAN_UNIFIQUE
/ip firewall nat add action=dst-nat chain=dstnat comment="Atalho Wi-Fi 192.168.20.250:80 -> Pi" dst-address=192.168.20.250 dst-port=80 protocol=tcp to-addresses=192.168.10.250 to-ports=80
/ip firewall nat add action=dst-nat chain=dstnat comment="Atalho Wi-Fi 192.168.20.250:22 -> Pi" dst-address=192.168.20.250 dst-port=22 protocol=tcp to-addresses=192.168.10.250 to-ports=22
/ip firewall nat add action=dst-nat chain=dstnat comment="GPS hairpin" dst-address-type=local dst-port=8086 in-interface-list=LAN protocol=tcp to-addresses=192.168.10.250 to-ports=8086
/ip firewall nat add action=dst-nat chain=dstnat comment="GPS hairpin" dst-address-type=local dst-port=8086 in-interface-list=LISTA_WIFI protocol=tcp to-addresses=192.168.10.250 to-ports=8086
/ip firewall nat add action=masquerade chain=srcnat comment="GPS hairpin" dst-address=192.168.10.250 dst-port=8086 protocol=tcp src-address=192.168.10.0/24
/ip firewall nat add action=masquerade chain=srcnat comment="TESTE E2320" out-interface=LAN_5
/ipv6 firewall filter add action=accept chain=input comment="FW6: aceitar estabelecidas" connection-state=established,related,untracked
/ipv6 firewall filter add action=drop chain=input comment="FW6: descartar invalidas" connection-state=invalid
/ipv6 firewall filter add action=accept chain=input comment="FW6: aceitar ICMPv6" protocol=icmpv6
/ipv6 firewall filter add action=accept chain=input comment="FW6: traceroute" dst-port=33434-33534 protocol=udp
/ipv6 firewall filter add action=accept chain=input comment="FW6: DHCPv6-PD do provedor" dst-port=546 protocol=udp src-address=fe80::/10
/ipv6 firewall filter add action=accept chain=input comment="FW6: WireGuard" dst-port=50000 protocol=udp
/ipv6 firewall filter add action=drop chain=input comment="FW6: bloquear acesso vindo de fora" in-interface-list=!LAN
/ipv6 firewall filter add action=accept chain=forward comment="FW6: aceitar estabelecidas" connection-state=established,related,untracked
/ipv6 firewall filter add action=drop chain=forward comment="FW6: descartar invalidas" connection-state=invalid
/ipv6 firewall filter add action=drop chain=forward comment="FW6: descartar hop-limit 1" hop-limit=equal:1 protocol=icmpv6
/ipv6 firewall filter add action=accept chain=forward comment="FW6: aceitar ICMPv6" protocol=icmpv6
/ipv6 firewall filter add action=drop chain=forward comment="FW6: bloquear entrada da internet" in-interface-list=!LAN
/ppp secret add comment="CASA2: RB750 casa da mae" name=casa2 profile=casa2 routes="192.168.30.0/24 10.98.0.2 1,192.168.31.0/24 10.98.0.2 1" service=l2tp
/snmp community set [ find default=yes ] addresses=127.0.0.1/32 read-access=no
/snmp community add addresses=192.168.10.250/32 name=<COMUNIDADE_SNMP>
/snmp set contact=Dono enabled=yes location="RB3011 principal" trap-community=<COMUNIDADE_SNMP>
/system clock set time-zone-name=America/Sao_Paulo
/system identity set name=CASA
/system routerboard settings set silent-boot=yes
/system scheduler add !days interval=5m name=cgnat-watch on-event=cgnat-watch policy=reboot,read,write,test start-time=startup
/system scheduler add comment="CASA2: se reiniciar, EoIP volta desligado" !days name=eoip-mae-seguranca on-event="/interface eoip disable [find name=eoip-mae]; /log warning \"CASA2: eoip-mae desligado no boot (seguranca)\"" policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon start-time=startup
/system script add dont-require-permissions=no name=cgnat-watch owner=admin policy=reboot,read,write,test source="\r\
    \n:global cgTries\r\
    \n:global cgHour\r\
    \n:local h [:pick [/system clock get time] 0 2]\r\
    \n:if (\$cgHour != \$h) do={ :set cgHour \$h; :set cgTries 0 }\r\
    \n:if ([:typeof \$cgTries] = \"nothing\") do={ :set cgTries 0 }\r\
    \n:local id [/ip address find where interface=LINK_UNIFIQUE]\r\
    \n:if ([:len \$id] = 0) do={ :return 0 }\r\
    \n:local ip [:pick [/ip address get \$id address] 0 [:find [/ip address get \$id address] \"/\"]]\r\
    \n:if ([:toip \$ip] in 100.64.0.0/10) do={\r\
    \n  :if (\$cgTries < 4) do={\r\
    \n    :set cgTries (\$cgTries + 1)\r\
    \n    /log warning (\"CGNAT detectado (IP \" . \$ip . \") - reconectando PPPoE, tentativa \" . \$cgTries)\r\
    \n    /interface pppoe-client disable LINK_UNIFIQUE\r\
    \n    :delay 10s\r\
    \n    /interface pppoe-client enable LINK_UNIFIQUE\r\
    \n    :delay 25s\r\
    \n    :local nid [/ip address find where interface=LINK_UNIFIQUE]\r\
    \n    :if ([:len \$nid] > 0) do={ /log warning (\"PPPoE voltou com IP \" . [/ip address get \$nid address]) }\r\
    \n  } else={\r\
    \n    /log error (\"CGNAT persistente (IP \" . \$ip . \") - 4 tentativas nesta hora, aguardando proxima hora\")\r\
    \n  }\r\
    \n}\r\
    \n"
/system logging action add name=piataques remote=192.168.10.250 remote-port=5514 target=remote
/system logging set 0 topics=info,!firewall
/system logging add action=piataques topics=firewall
/tool bandwidth-server set enabled=no
/tool mac-server set allowed-interface-list=LAN
/tool mac-server mac-winbox set allowed-interface-list=LAN
/tool sniffer set file-limit=2000KiB file-name=wifi.pcap filter-interface=LINK_UNIFIQUE filter-ip-protocol=tcp filter-port=8086 memory-limit=200KiB only-headers=yes
/user group add comment="Zabbix: so leitura via REST" name=zabbix-leitura policy=read,api,rest-api,!local,!telnet,!ssh,!ftp,!reboot,!write,!policy,!test,!winbox,!password,!web,!sniff,!sensitive,!romon
/user group add comment="Painel /rede: so lista SEM_INTERNET (via REST, so do Pi)" name=painel-corte policy=read,write,api,rest-api,!local,!telnet,!ssh,!ftp,!reboot,!policy,!test,!winbox,!password,!web,!sniff,!sensitive,!romon
/user ssh-keys add info=mac-claude-rb key="<CHAVE_PUBLICA_REMOVIDA>" user=admin
/user ssh-keys add info=Dono-pi key="<CHAVE_PUBLICA_REMOVIDA>" user=admin
/interface bridge port add bridge=BRIDGE_LAN interface=WIFI pvid=20
/interface bridge port add bridge=BRIDGE_LAN interface=ether4
/interface bridge port add bridge=BRIDGE_LAN interface=MAC
/interface bridge port add bridge=BRIDGE_LAN interface=ether6
/interface bridge port add bridge=BRIDGE_LAN interface=ether7
/interface bridge port add bridge=BRIDGE_LAN interface=ether8
/interface bridge port add bridge=BRIDGE_LAN interface=ether9
/interface bridge port add bridge=BRIDGE_LAN interface=ether10
/interface bridge port add bridge=BRIDGE_LAN interface=sfp1
/interface bridge port add bridge=APP interface=veth-adguard
/interface bridge port add bridge=APP interface=veth-ntfy
/interface bridge port add bridge=APP interface=veth-gpon
/interface bridge port add bridge=BR_CASA2 comment=CASA2 interface=eoip-casa2
/interface bridge port add bridge=BRIDGE_LAN comment="CASA2: RB750 da mae" frame-types=admit-only-untagged-and-priority-tagged interface=eoip-mae
/interface bridge vlan add bridge=BRIDGE_LAN comment="VLAN20 Wi-Fi" tagged=BRIDGE_LAN untagged=WIFI vlan-ids=20
