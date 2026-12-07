# Rede doméstica: documentação

Documentação da rede de casa: MikroTik RB3011, Wi-Fi em VLAN, DNS com bloqueio de anúncios num Raspberry Pi, monitoramento com Zabbix e acesso remoto por WireGuard.

> **Sem segredos.** Este repositório **não** contém senhas, logins, usuário PPPoE, chaves, hashes, comunidade SNMP, serial do roteador, DDNS ou IP público. MACs aparecem só com o prefixo do fabricante (`AA:BB:CC:XX:XX:XX`). O export do roteador passa por [`scripts/sanitizar.py`](scripts/sanitizar.py).

## Visão geral

```mermaid
flowchart TB
    NET((Internet)) --- ONU["ONU ZTE F6600P<br/>192.168.199.1"]
    ONU -- "ether1 · PPPoE" --> RB["MikroTik RB3011UiAS<br/>RouterOS 7.25"]

    RB -- "ether3 · LAN" --> PI["Raspberry Pi 3B+<br/>192.168.10.250<br/>AdGuard · Zabbix · GPS"]
    RB -- "ether4 · LAN" --> MAC["Mac mini<br/>192.168.10.231"]
    RB -- "ether2 · VLAN 20 untagged" --> MESH["Mesh ZTE H3601P<br/>modo ponte · 192.168.20.3"]

    MESH -.-> PC["Notebook<br/>192.168.20.245"]
    MESH -.-> CAM["Câmeras IP<br/>192.168.20.2 / .222 / .229"]
    MESH -.-> CEL["Celulares, TVs<br/>DHCP 192.168.20.50-249"]

    VPN["Clientes WireGuard<br/>10.9.0.0/24"] -. "UDP 50000" .-> RB

    MAE["RB750 · casa da mãe<br/>LAN 192.168.30.0/24<br/>câmeras 192.168.31.0/24"] == "L2TP/IPsec 10.98.0.0/30<br/>+ EoIP (Winbox)" ==> RB
```

## Redes

| Rede | Faixa | Gateway | Uso |
|---|---|---|---|
| LAN (cabo) | 192.168.10.0/24 | 192.168.10.1 | Pi, Mac mini, equipamentos confiáveis |
| Wi-Fi (VLAN 20) | 192.168.20.0/24 | 192.168.20.1 | Tudo que conecta pelo mesh |
| VPN WireGuard | 10.9.0.0/24 | 10.9.0.1 | Acesso remoto |
| Containers (bridge `APP`) | 172.20.0.0/24 | 172.20.0.1 | Containers do RB (desativados, ver abaixo) |
| Acesso à ONU | 192.168.199.0/24 | — | RB usa .250 para abrir o painel da ONU |
| Túnel casa da mãe | 10.98.0.0/30 | 10.98.0.1 | L2TP/IPsec RB3011 ↔ RB750 |
| Casa da mãe (LAN) | 192.168.30.0/24 | 192.168.30.1 | Portas 4 e 5 da RB750 |
| Casa da mãe (câmeras) | 192.168.31.0/24 | 192.168.31.1 | Portas 2 e 3 da RB750, isolada |
| Porta 5 (teste) | 192.168.40.0/24 | 192.168.40.1 | Simula a internet da casa da mãe; só sai para a internet |

DHCP: LAN `.50-.250`, Wi-Fi `.50-.249`, lease de 12h. Os equipamentos fixos têm lease estático.

## Portas do RB3011

| Porta | Nome | Ligado em |
|---|---|---|
| ether1 | WAN_UNIFIQUE | Fibra (ONU), PPPoE `LINK_UNIFIQUE`, MTU 1492 |
| ether2 | WIFI | Mesh ZTE (untagged, PVID 20) |
| ether3 | MAC | Raspberry Pi |
| ether4 | — | Mac mini |
| ether5 | LAN_5 | Rede separada 192.168.40.x (teste da RB750), sem acesso à rede de casa |
| ether6-10, sfp1 | — | Livres (desativadas) |

`BRIDGE_LAN` usa `vlan-filtering=yes`, e a VLAN 20 vira a interface `VLAN20_WIFI`.

## Equipamentos

| Equipamento | IP | Função |
|---|---|---|
| MikroTik RB3011UiAS | 192.168.10.1 / 192.168.20.1 | Roteador, firewall, DHCP, DNS cache, WireGuard |
| ONU ZTE F6600P | 192.168.199.1 | Fibra do provedor (bridge) |
| Mesh ZTE H3601P | 192.168.20.3 | Wi-Fi, em modo controlador/ponte |
| Raspberry Pi 3B+ (`gravador`) | 192.168.10.250 | AdGuard Home, Zabbix 7, GPS, gravação de câmeras |
| Mac mini 2011 | 192.168.10.231 (cabo) | Estação de administração |
| Notebook | 192.168.20.245 | Estação de administração |
| Câmeras IP / DVR | 192.168.20.2, .222, .229 | Câmeras |
| MikroTik RB750 (`CASA-MAE`) | 192.168.30.1 · Winbox 192.168.10.5 | Roteador da casa da mãe, túnel até aqui |

## DNS

```
cliente ─► RB (porta 53, forçado por NAT) ─► AdGuard no Pi (192.168.10.250) ─► Quad9 / AdGuard DoH
```

- Todo DNS da LAN e do Wi-Fi é redirecionado para o RB (`DNS forcado AdGuard`), mesmo que o aparelho tente usar outro servidor. O próprio Pi fica fora dessa regra, para não criar um loop.
- O RB só usa o Pi (`/ip dns servers=192.168.10.250`), sem DNS público de reserva.
- O DNS-over-TLS/QUIC (porta 853) é bloqueado no Wi-Fi, para os aparelhos não driblarem o filtro.
- AdGuard Home v1.0: modo de bloqueio `nxdomain`, listas AdGuard DNS, AdAway e HaGeZi Pro (cerca de 425 mil regras), upstreams DoH Quad9 e AdGuard sem filtro. O painel fica em `:3000` no Pi.

> Se o Pi cair, a casa fica sem DNS. Essa foi uma escolha consciente, porque um DNS de reserva deixaria passar anúncios.

## Firewall (resumo)

**Entrada no roteador**
- Aceita conexões estabelecidas, ping e WireGuard (UDP 50000).
- SSH, Winbox e WebFig só para a lista `ADMIN` (Mac, notebook, VPN do notebook) e só a partir da LAN, da VPN e de 2 IPs do Wi-Fi.
- Telnet, FTP, API e bandwidth-server desligados. MAC-Winbox só na LAN.
- Bloqueia todo o resto que vem de fora.

**Encaminhamento**
- O Wi-Fi não acessa a LAN nem os containers. Exceções: o notebook e o Mac (administração) e o atalho `192.168.20.250 → Pi` (painel Zabbix).
- A LAN não inicia conexões para o Wi-Fi. Exceção: o Pi, para o Zabbix monitorar.
- A VPN acessa as redes internas, conforme o perfil do peer.
- Containers não iniciam conexões para a LAN.
- Fasttrack para conexões estabelecidas.
- Da internet, só entra o que tem port forward explícito.

**IPv6**: firewall próprio. Bloqueia tudo que vem de fora, aceitando só ICMPv6, DHCPv6-PD do provedor, traceroute e WireGuard.

## Portas abertas para a internet

| Porta | Destino | Motivo |
|---|---|---|
| UDP 50000 | RB | WireGuard |
| TCP 8086 | Pi (nginx) | GPS / OwnTracks: só `/pub`, conteúdo criptografado |

O Zabbix externo (8443) foi fechado em 29/11/2026. Agora o acesso é só pela VPN.

## VPN (WireGuard)

Uma interface `wireguard-native`, rede 10.9.0.0/24. Os peers têm dois perfis:

| Perfil | Rotas liberadas |
|---|---|
| Acesso total (celular e notebook do dono) | 10.9.0.0/24, 192.168.10.0/24, 192.168.20.0/24, 172.20.0.0/24, 192.168.199.0/24 |
| Só GPS | 192.168.10.250/32 (OwnTracks no Pi) |

No notebook (Linux), a conexão `WG Casa` do NetworkManager não liga sozinha: ative só fora de casa.

## Monitoramento (Zabbix no Pi)

- Zabbix 7.0, com MariaDB, nginx e PHP-FPM.
- O RB é lido por SNMP, restrito ao IP do Pi, e pela API REST com um usuário só de leitura (grupo `zabbix-leitura`).
- No mapa da rede, o consumo por aparelho vem do Kid Control do RB, só no modo contagem, sem limites.
- O Zabbix também monitora a ONU, o mesh, as câmeras, os celulares, o AdGuard e a latência do DNS.

## Automação no RB

- **`cgnat-watch`**, a cada 5 min: se o PPPoE receber um IP de CGNAT (100.64.0.0/10), reconecta, no máximo 4 vezes por hora, e registra no log.

## 📍 GPS da família (OwnTracks no Pi)

Rastreador próprio, no lugar de apps como Life360: os celulares mandam a posição para o Raspberry Pi de casa, e nada fica em servidor de terceiros.

> As fotos abaixo usam **dados de demonstração** (dois celulares fictícios num centro de cidade qualquer). A localização real da casa e da família não aparece aqui.

![Mapa do GPS com trajetos e paradas (demonstração)](img/gps.jpg)

**Como ler o mapa:**

- **Pino colorido com nome:** onde cada celular está agora. A cor é a do celular na lista; o círculo claro em volta é a precisão do GPS (±12 m, por exemplo).
- **Linha colorida:** o trajeto do dia de cada celular.
- **Bolinha numerada:** cada parada de 10 minutos ou mais, em ordem (1, 2, 3…). Clicando, mostra de que hora a que hora ficou ali.
- **Círculo laranja tracejado com 📌:** um "lugar" cadastrado (Casa, Trabalho…). É a cerca que gera os avisos.
- No canto de cima à direita dá para trocar **Satélite / Mapa**; a escolha fica salva no navegador.

**Painel da direita:**

- **Data + Hoje:** escolhe o dia. Dá para voltar até 30 dias e ver por onde cada um andou; histórico mais velho é apagado sozinho.
- **Celulares:** última posição de cada um, há quanto tempo chegou, precisão e bateria (⚡ = carregando). Fica cinza se o celular não manda nada há mais de 30 min.
- **Paradas do dia:** a lista das paradas, com o nome do lugar quando ela cai dentro de um lugar cadastrado.

![Lugares e avisos de chegada e saída (demonstração)](img/gps-avisos.jpg)

- **Lugares (avisos):** os lugares cadastrados e o raio de cada um. **+ Adicionar lugar** e depois um clique no mapa cria um novo; 🗑 apaga.
- **Chegadas e saídas:** quem entrou ou saiu de cada lugar e a hora. Cada evento também vai como **notificação no celular** pelo ntfy ("Celular 1 chegou em Casa").

**Como funciona** (arquivos em [`gps/`](gps/)):

1. No celular, o app **OwnTracks** (Android/iOS) em modo HTTP manda a posição, **criptografada no próprio celular** (libsodium), para a porta pública 8086 de casa.
2. A porta 8086 é um nginx que só aceita `POST /pub` e responde 404 para todo o resto ([`nginx-gps-publico.conf`](gps/nginx-gps-publico.conf)). Tem limite de 20 pedidos por minuto por IP. **O mapa não fica aberto para a internet.**
3. O receptor ([`ot-server.py`](gps/ot-server.py), Python puro, porta 8085 só na rede de casa) confere usuário e senha de cada celular, descriptografa, descarta posições com precisão pior que 300 m e guarda um arquivo por pessoa por dia.
4. Ele calcula as paradas (ficou num raio de 100 m por 10 min ou mais) e as cercas: entrou no raio de um lugar = "chegou"; saiu do raio + 50 m de folga = "saiu". A folga evita aviso repetido quando o GPS oscila na borda.
5. O mapa ([`mapa.html`](gps/mapa.html), com Leaflet) só abre na rede de casa ou pela VPN, com login, e se atualiza a cada 30 s.

Senhas dos celulares, chaves de criptografia e o token do ntfy ficam em arquivos separados no Pi (`~/.owntracks.env`, `~/.owntracks-keys.json`, `~/.owntracks-ntfy.json`) e **não estão neste repositório**.

## Globo: para onde a casa conecta

![Globo ao vivo: mísseis saindo de casa para cada servidor](img/globo.gif)

Página extra no Pi (`/rede/destinos/`), que também aparece como um globo girando dentro do mapa, ligado ao Pi. **Cada vez que um aparelho da casa manda dados para algum lugar, sai um "míssil" de casa até o servidor de destino**, com um anel de impacto quando chega, no estilo dos mapas de ataques hacker ao vivo.

![Painel com países, empresas e aparelhos](img/destinos.jpg)

**Como funciona**

1. O coletor ([`destinos/coletor.py`](destinos/coletor.py), serviço systemd no Pi) lê a tabela de conexões do RB3011 a cada 10 s pela API REST, com um usuário só de leitura.
2. Ele fica só com as conexões de aparelhos da casa para IPs públicos e localiza cada IP **offline**, com as bases DB-IP Lite (cidade e empresa/ASN, CC BY 4.0). Nada é enviado para fora.
3. Ele junta o tráfego por destino, país, empresa e aparelho, e grava um `dados.json`.
4. A página ([`destinos/index.html`](destinos/index.html), com [globe.gl](https://github.com/vasturiano/globe.gl)) lê o JSON e dispara um míssil para cada destino que recebeu bytes desde a última leitura.
5. Lateral: países, empresas e aparelhos que mais trafegaram no dia, conexões abertas agora e filtro por aparelho. Para descobrir para onde a câmera chinesa ou a TV mandam dados, basta escolher o aparelho no filtro.

Leve para um Raspberry Pi 3: o coletor usa uns 27 MB de RAM. O globo precisa de WebGL no navegador; em máquinas sem aceleração de vídeo, como um Mac antigo com OCLP sem Metal, ele não aparece.

> Observação: muitos serviços (Google, Meta, Netflix) têm servidores no Brasil, então "Brasil" no gráfico não quer dizer empresa brasileira.

### 🔴 Ataques chegando (reais)

![Ataques bloqueados chegando como mísseis vermelhos](img/ataques.gif)

O mesmo globo mostra **as tentativas de invasão que o firewall bloqueou**: cada uma vira um míssil vermelho saindo do país do atacante até a casa, com um anel vermelho de impacto. Não é simulação: são robôs que varrem a internet o tempo todo atrás de portas abertas (SSH, Telnet, Área remota, VoIP, câmeras...). O IP de casa leva dezenas de milhares dessas tentativas por semana.

![Painel com ataques por país e porta](img/ataques.jpg)

**Como funciona**

- As regras de bloqueio do RB3011 (entrada vinda da internet) têm `log=yes log-prefix=ATQ`.
- Uma ação de log manda só o tópico `firewall` por syslog UDP para o Pi (porta 5514). Esses registros não entram no log em memória do RB.
- O coletor escuta essa porta, aceita mensagens só do IP do roteador, extrai o IP de origem, o protocolo e a porta de destino, localiza o IP offline e conta por país e serviço.
- A página dispara os mísseis vermelhos para os ataques novos e mostra o placar do dia na lateral.

Não abre nenhuma porta nem muda o bloqueio: só desenha o que o firewall já bloqueava.

## 🔥 Calor da internet

![Mapa de calor do uso da internet por hora](img/calor.jpg)

Página `/rede/calor/`: uma grade de **7 dias × 24 horas**, com a cor indicando o uso médio do link de fibra em cada hora. Passando o mouse, aparece também a maior rajada. Dá para ver download ou upload e alternar entre "últimos 7 dias" e "média por dia da semana". Os cartões mostram o pico, a maior rajada, a média, o horário mais pesado e **quanto do plano contratado (800 Mbps) foi usado**.

- Roda inteiro no navegador, pela API do Zabbix (mesmo login do mapa): `trend.get` para as médias por hora e `history.get` para os dias recentes.
- Itens `mapa.down[14]` e `mapa.up[14]` do RB3011 (interface PPPoE): histórico de 7 dias e tendência de 1 ano.
- Código: [`calor/index.html`](calor/index.html).

## 🚫 Cortar a internet de um aparelho

![Painel para cortar ou liberar a internet por aparelho](img/corte.jpg)

Botão **🚫 internet** no mapa. Abre a lista de aparelhos da casa (vinda do DHCP do RB), cada um com um botão **com internet / sem internet**.

- Cortar só tira a **internet**: o aparelho continua na rede de casa. Por exemplo, uma câmera continua gravando no Pi sem falar com a China.
- O corte é imediato: a API põe o IP na address-list `SEM_INTERNET` e derruba as conexões já abertas (que estariam em *fasttrack*).
- No RB, uma regra no topo da chain forward: `drop src-address-list=SEM_INTERNET out-interface-list=WAN`. Ela fica antes das regras que liberam tráfego e do fasttrack.

**Segurança do botão**
- A API ([`painel/painel.py`](painel/painel.py)) só escuta em `127.0.0.1`, atrás do nginx, e **só aceita quem tem sessão válida no Zabbix**.
- Usa um usuário próprio no RB, `painel`, com as políticas `read,write,api,rest-api`: sem SSH, Winbox, WebFig nem acesso a senhas, e **aceito só a partir do IP do Pi**.
- Só mexe na lista `SEM_INTERNET`, só aceita IPs da LAN e do Wi-Fi e recusa o IP do roteador e do Pi.
- Roda como um usuário de sistema sem shell e sem sudo, com o systemd travado (ver abaixo).

## 🔒 Segurança do Raspberry Pi

O Pi virou peça central (DNS, Zabbix, câmeras, GPS, botão de corte), então foi endurecido em 06/12/2026:

| Problema encontrado | Correção | Arquivo |
|---|---|---|
| `sudo nmap -O *` liberado para o usuário do Zabbix (o nmap aceita scripts, então quem invadisse o Zabbix virava **root**) | Wrapper que só aceita **um IPv4 da rede de casa** e sudoers apontando para ele | [`zbx-nmap-os`](seguranca/zbx-nmap-os) |
| Serviços novos (globo e botão de corte) rodando como root | Usuário de sistema `painelsvc` sem shell; systemd com `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`, sem capabilities, só uma pasta gravável | [`systemd-servico-seguro.conf`](seguranca/systemd-servico-seguro.conf) |
| 58 atualizações pendentes, nenhuma automática | `apt upgrade` + `unattended-upgrades` (segurança automática) | — |
| SSH aceitava senha e login de root | **Só chave**, sem root, `MaxAuthTries 3` | [`sshd-so-chave.conf`](seguranca/sshd-so-chave.conf) |
| Sem firewall no Pi: qualquer aparelho da rede de cabo chegava no SSH, no VNC e no painel do AdGuard | nftables: SSH, VNC, painel do AdGuard e agente Zabbix **só para PC, Mac e VPN do dono**; o resto (DNS, web, GPS) segue normal | [`nftables-pi.nft`](seguranca/nftables-pi.nft) |
| Porta pública do GPS (8086) sem limite de tentativas | `limit_req` (20/min por IP, rajada de 10) e `limit_conn`, resposta 429 | [`nginx-limite-gps.conf`](seguranca/nginx-limite-gps.conf) |

Já estava bom: o MariaDB escuta só em `127.0.0.1`, o RB isola o Wi-Fi da LAN, e o acesso externo ao Zabbix foi fechado (só pela VPN).

## 📊 Painel no Grafana

Painel completo em `http://192.168.10.250/grafana/` (nó laranja no mapa, ligado ao Pi, e botão **📊 grafana** no topo do `/rede`).

![Painel Casa - Rede no Grafana](img/grafana.jpg)

### Como ler o painel, parte por parte

No topo à direita fica o **período** (padrão: últimas 6 horas; dá para trocar para 24h, 7 dias…) e o **Refresh**, que atualiza sozinho a cada 1 minuto. Os dados vêm do Zabbix, que coleta a cada 1 minuto.

#### 1. Agora: os números do momento

![Linha "Agora"](img/grafana-agora.jpg)

| Quadro | O que mostra | Cores |
|---|---|---|
| ↓ Download agora | Quanto a casa inteira está baixando neste minuto (porta da fibra na RB3011). | Azul (só informação) |
| ↑ Upload agora | Quanto a casa está enviando. | Azul |
| Latência Google | Tempo de ida e volta até o Google. É o "lag". | Verde < 40 ms, amarelo até 100 ms, vermelho acima |
| Anúncios bloqueados hoje | Quantos pedidos de anúncio/rastreador o AdGuard bloqueou desde meia-noite. | Roxo |
| % DNS bloqueado | De todos os nomes de site pedidos hoje, quantos % eram propaganda/rastreio. | Roxo |
| Tentativas barradas hoje | Quantas conexões de fora (robôs da internet procurando porta aberta) o firewall da RB derrubou hoje. É normal ter milhares. | Verde < 2.000, amarelo até 10.000, vermelho acima |
| Firewall do Pi | Se o firewall do Raspberry Pi está ativo. | Verde "Ligado" / vermelho "DESLIGADO" |
| SSH aceita senha? | Se o Pi aceita login por senha no SSH (o certo é **Não**, só chave). | Verde "Não" / vermelho "SIM" |

#### 2. Internet (fibra 800 Mbps)

![Internet e latência](img/grafana-internet.jpg)

- **Internet: download e upload** (esquerda): o uso da fibra ao longo do tempo. Verde = download, amarelo = upload. A linha tracejada vermelha em **800 Mbps** é o limite do plano; se o gráfico encosta nela, a internet está no talo.
- **Latência (ms)** (direita): tempo de resposta até o Google (verde), Cloudflare (amarelo) e o DNS do próprio Pi (azul). Linha baixa e reta = internet saudável. Picos isolados (como o de 1 s) são um instante de lentidão; picos seguidos indicam problema na operadora ou rede cheia.

#### 2b. Teste de velocidade (a cada 2 h)

![Teste de velocidade](img/grafana-velocidade.jpg)

O Pi roda o `speedtest` a cada 2 horas (cron) e o Zabbix guarda cada resultado. Serve de prova para reclamar com a operadora.

- **Último teste** (download, upload, ping): o resultado mais recente.
- **Média 7 dias** e **Pior dos 7 dias**: o que a operadora entregou na semana. O pior valor em vermelho mostra quando a internet caiu de verdade.
- **Histórico dos testes**: cada ponto é um teste, sempre dos últimos 7 dias, independente do período escolhido no topo.
- Cores do download: vermelho abaixo de 100 Mbps, amarelo até 150, verde acima. Upload: vermelho abaixo de 50.

> **Limite:** o Raspberry Pi 3B+ tem rede de no máximo ~300 Mbps, então ele **nunca vai medir os 800 Mbps** do plano. O teste mostra quedas e variações, não o máximo da fibra. Se a casa estiver usando a internet na hora do teste, o resultado também cai.

#### 3. Aparelhos: quem está usando a internet

![Download por aparelho e ranking](img/grafana-aparelhos.jpg)

- **Download por aparelho**: uma linha colorida por aparelho (nomes na legenda embaixo). Mostra quem puxou banda e quando. Clicar num nome da legenda deixa só aquele aparelho no gráfico.
- **Quem mais baixou (média no período)**: ranking do período escolhido, do que mais usou para o que menos usou. Vermelho = mais uso, verde = pouco.
- Os números vêm da RB3011 (contadores por IP, "kid control"), lidos pelo Zabbix via REST.

![Upload por aparelho](img/grafana-upload.jpg)

- **Upload por aparelho**: o mesmo, mas do que cada aparelho **envia**. Câmeras e o Pi aparecem aqui porque mandam vídeo/backup; um aparelho comum com upload alto e constante merece atenção.

#### 4. Equipamentos e segurança

![CPU, temperatura, tentativas barradas e problemas](img/grafana-equipamentos.jpg)

- **CPU (%)**: uso do processador do Raspberry Pi (verde) e dos 2 núcleos da RB3011 (amarelo/azul). O Pi fica alto porque grava as câmeras e roda o Zabbix; a RB tranquila fica abaixo de 30%.
- **Temperatura (°C)**: RB3011 (verde) e o módulo óptico da ONU (amarelo). Entre 25 e 45 °C está ótimo.
- **Tentativas barradas na RB (acumulado do dia)**: o contador de ataques bloqueados subindo durante o dia. A queda brusca no meio do gráfico é a RB reiniciando: o contador volta a zero.
- **Problemas abertos no Zabbix**: os alertas ativos agora, com hora de início e gravidade (info, aviso, média, alta). Quando o problema some, a linha sai sozinha.

![Nó do Grafana no mapa ao vivo](img/grafana-mapa.jpg)

Como foi montado (arquivos em [`grafana/`](grafana/)):

- O Grafana escuta só em `127.0.0.1:3001`, e o nginx publica em `/grafana/`. A porta 3000 já é do AdGuard.
- Visitante entra como **somente leitura**, sem login. Plugins não se atualizam sozinhos, e o serviço tem limite de memória (o Pi tem 1 GB).
- Os dados vêm direto do banco do Zabbix por um usuário MariaDB **só leitura**. Ele entra pelo socket local (`unix_socket`), sem senha, e só vê as tabelas de itens, histórico e problemas.
- O painel é gerado por [`gerar_painel.py`](grafana/gerar_painel.py) e carregado por provisioning ([`fonte-zabbix-db.yaml`](grafana/fonte-zabbix-db.yaml), [`painel-provider.yaml`](grafana/painel-provider.yaml)).

### Status de segurança no Zabbix

O [`seg-status`](seguranca/seg-status) roda a cada 5 minutos e grava o estado do Pi. O agente Zabbix lê esse estado com a chave `seg[...]`: firewall ativo, SSH com senha ou root, atualizações pendentes, se precisa reiniciar, atualização automática e tentativas barradas hoje.

Alertas criados: **firewall do Pi desligado** (alta), **SSH aceitando senha** (média) e **Pi precisa reiniciar** (info).

## 🏠 Casa da mãe (RB750 + túnel)

Uma RB750 (RouterOS 6.49) vai para a casa da mãe para dar acesso às câmeras de lá a partir daqui. O lado de lá tem IP público. O PPPoE fica criado e **desligado** até o provedor mandar os dados.

| Porta da RB750 | Rede | Uso |
|---|---|---|
| ether1 | internet | DHCP do modem (distância 5) ou PPPoE `pppoe-out1` (distância 1) |
| ether2, ether3 | `bridge-cam` 192.168.31.0/24 | AP Wi-Fi das câmeras. Têm internet, mas **não** entram na LAN nem no túnel |
| ether4, ether5 | `bridge-lan` 192.168.30.0/24 | Rede normal da casa |

**Túnel:** L2TP com IPsec obrigatório (`use-ipsec=required`, MS-CHAPv2). A RB750 é a cliente e conecta no **DDNS da própria MikroTik** (`/ip cloud`), que se atualiza sozinho quando o IP de casa muda. Por isso volta sozinha depois de queda de energia. A RB3011 recebe as rotas 192.168.30.0/24 e 192.168.31.0/24 pelo `ppp secret`.

- Firewall da RB3011: aceita UDP 500/4500, ESP e L2TP **só dentro do IPsec**. A casa da mãe **não abre** conexão para cá (`CASA2: casa da mae nao abre conexao para ca`).
- Firewall da RB750: entrada só da LAN e do túnel. As câmeras só usam DNS e DHCP do roteador.
- **Neighbors / Winbox:** um EoIP (MTU 1300, sem fast-path) dentro do túnel liga a RB750 na LAN de cabo com o IP 192.168.10.5. Assim ela aparece no Winbox junto com a RB3011. A RB3011 também a vê em *IP → Neighbors* pelo túnel (lista `DESCOBERTA`).
- **Segurança:** a primeira tentativa de EoIP na VLAN do Wi-Fi coincidiu com reinícios da RB3011 pelo watchdog. Por isso a ponte tem `admin-mac` fixo e um scheduler desliga o `eoip-mae` a cada boot. Depois de reiniciar, ele precisa ser religado à mão. O túnel das câmeras continua de pé.
- Acesso administrativo à RB750: usuário próprio **só por chave SSH** (RSA, exigência do RouterOS 6), restrito às redes de casa e ao túnel.

Configuração (sem segredos, troque os `<...>`): [`casa-mae/rb750-casa-mae.rsc`](casa-mae/rb750-casa-mae.rsc) e [`casa-mae/rb3011-tunel.rsc`](casa-mae/rb3011-tunel.rsc).

No mapa ao vivo, a casa da mãe aparece ligada na RB3011. A linha mostra ↓/↑ do túnel (interface 28 do SNMP, itens `mapa.down[28]` e `mapa.up[28]`) e fica **vermelha** quando o túnel cai.

![Casa da mãe no mapa](img/casa-mae-mapa.jpg)

## 🎥 Gravações das câmeras: 7 dias

As câmeras gravam ~4,3 GB/dia no disco USB do Pi, que também guarda o banco do Zabbix. Com o Google Drive cheio, o disco lotou e derrubou o banco. Agora o [`seguranca/limpa-cameras`](seguranca/limpa-cameras) roda a cada 30 min ([`.timer`](seguranca/limpa-cameras.timer)):

1. apaga gravações com mais de **7 dias**;
2. se o disco USB passar de 90%, move as mais antigas para o cartão SD;
3. se o SD passar de 85%, apaga as mais antigas de lá.

## Histórico e pendências

- **01/12/2026:** o pendrive do RB (containers AdGuard, ntfy e Controle GPON) falhou com erro de I/O. O AdGuard foi migrado para o Pi.
- **06/12/2026:**
  - a internet caiu (fatura). Na volta o IP público mudou várias vezes, e duas reconexões caíram em CGNAT. Resolvido reconectando o PPPoE;
  - o disco USB do Pi encheu (gravações) e derrubou o banco do Zabbix. Entrou a limpeza de 7 dias;
  - foi montado o túnel com a casa da mãe.
- **Pendente:**
  - recuperar os dados do pendrive;
  - migrar o ntfy e o Controle GPON para o Pi;
  - remover os containers e a bridge `APP` do RB.

## Arquivos

- [`config/rb3011.rsc`](config/rb3011.rsc): export completo do RB, já limpo.
- [`scripts/sanitizar.py`](scripts/sanitizar.py): limpa um export novo antes de publicar.
- [`destinos/`](destinos/): coletor e página do globo "para onde a casa conecta".
- [`calor/`](calor/): mapa de calor do uso da internet.
- [`painel/`](painel/): API e botão para cortar a internet por aparelho.
- [`seguranca/`](seguranca/): firewall, SSH, systemd, nginx e status de segurança do Pi.
- [`gps/`](gps/): receptor OwnTracks, mapa e o nginx da porta pública (sem senhas nem chaves).
- [`grafana/`](grafana/): painel do Grafana e a fonte de dados (Zabbix, só leitura).
- [`casa-mae/`](casa-mae/): RB750 da casa da mãe e lado de casa do túnel L2TP/IPsec + EoIP.

Para atualizar:

```sh
ssh admin@192.168.10.1 '/export terse hide-sensitive' | python3 scripts/sanitizar.py > config/rb3011.rsc
git diff   # confira antes de commitar
```

## Mapa ao vivo (Zabbix)

Página de status no Pi (`http://192.168.10.250/rede`), alimentada pelo Zabbix: tráfego por link, latência, sinal da fibra, câmeras e aparelhos.

![Mapa da rede ao vivo](img/mapa-rede.png)
