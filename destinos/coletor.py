#!/usr/bin/env python3
"""Coletor 'para onde a casa conecta': le conexoes do RB (REST), geolocaliza e grava JSON."""
import json, os, re, time, socket, threading, base64, ipaddress, urllib.request, maxminddb

CONF = dict(l.strip().split("=", 1) for l in open("/etc/destinos.conf") if "=" in l)
OUT = "/usr/share/zabbix/rede/destinos/dados.json"
CITY = maxminddb.open_database("/opt/destinos/city.mmdb")
ASN = maxminddb.open_database("/opt/destinos/asn.mmdb")
AUTH = "Basic " + base64.b64encode(f"{CONF['RB_USER']}:{CONF['RB_PASS']}".encode()).decode()
INTERVALO = 10

def rest(path):
    r = urllib.request.Request(CONF["RB_URL"] + "/rest" + path, headers={"Authorization": AUTH})
    return json.load(urllib.request.urlopen(r, timeout=15))

geo_cache, nomes, nomes_ts = {}, {}, 0
def geo(ip):
    g = geo_cache.get(ip)
    if g is None:
        c = CITY.get(ip) or {}; a = ASN.get(ip) or {}
        loc = c.get("location", {})
        g = {"pais": c.get("country", {}).get("names", {}).get("pt-BR") or c.get("country", {}).get("names", {}).get("en", "?"),
             "cc": c.get("country", {}).get("iso_code", "??"),
             "cidade": c.get("city", {}).get("names", {}).get("en", ""),
             "lat": loc.get("latitude"), "lon": loc.get("longitude"),
             "org": a.get("autonomous_system_organization", "?")}
        if len(geo_cache) > 20000: geo_cache.clear()
        geo_cache[ip] = g
    return g

def atualiza_nomes():
    global nomes, nomes_ts
    if time.time() - nomes_ts < 300: return
    n = {}
    for l in rest("/ip/dhcp-server/lease?.proplist=address,comment,host-name"):
        nome = (l.get("comment") or l.get("host-name") or "").replace("Fixo via Zabbix: ", "")
        if nome: n[l["address"]] = nome
    n.update({"192.168.10.250": "Raspberry Pi", "192.168.10.1": "RB3011"})
    nomes, nomes_ts = n, time.time()

def privado(ip):
    try: a = ipaddress.ip_address(ip)
    except ValueError: return True
    return a.is_private or a.is_loopback or a.is_multicast or a.is_reserved or a in ipaddress.ip_network("100.64.0.0/10")

# ---- ataques: o RB manda por syslog (UDP 5514) os pacotes que o firewall bloqueou (log-prefix ATQ)
PORTAS = {"21": "FTP", "22": "SSH", "23": "Telnet", "25": "SMTP", "53": "DNS", "80": "HTTP", "443": "HTTPS", "445": "SMB",
          "554": "RTSP câmera", "1433": "MS SQL", "1723": "VPN PPTP", "1900": "UPnP", "2323": "Telnet", "3306": "MySQL",
          "3389": "Área remota", "5060": "VoIP SIP", "5900": "VNC", "6379": "Redis", "7547": "TR-069", "8080": "HTTP alt",
          "8291": "Winbox", "8728": "API MikroTik", "37777": "DVR", "34567": "DVR XMEye"}
RX = re.compile(r"ATQ .*?proto (\w+).*?, ([\d.]+):\d+->[\d.]+:(\d+)")
atq_lock = threading.Lock()
atq = {"seq": 0, "recentes": [], "data": time.strftime("%Y-%m-%d"), "total": 0, "paises": {}, "portas": {}}
def escuta_ataques():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("0.0.0.0", 5514))
    while True:
        msg, (origem, _) = s.recvfrom(2048)
        if origem != "192.168.10.1": continue
        m = RX.search(msg.decode(errors="replace"))
        if not m: continue
        proto, ip, porta = m.groups()
        if privado(ip): continue
        g = geo(ip); nome = PORTAS.get(porta, f"porta {porta}")
        with atq_lock:
            if atq["data"] != time.strftime("%Y-%m-%d"):
                atq.update({"data": time.strftime("%Y-%m-%d"), "total": 0, "paises": {}, "portas": {}})
            atq["seq"] += 1; atq["total"] += 1
            atq["paises"][g["pais"]] = atq["paises"].get(g["pais"], 0) + 1
            atq["portas"][nome] = atq["portas"].get(nome, 0) + 1
            atq["recentes"].append({"seq": atq["seq"], "ip": ip, "porta": porta, "servico": nome, "proto": proto, **g})
            del atq["recentes"][:-120]

ultimo = {}            # conn id -> bytes ja contados
dia = {"data": time.strftime("%Y-%m-%d"), "paises": {}, "orgs": {}, "aparelhos": {}}
casa = None

def main():
    global casa, ultimo, dia
    while True:
        t0 = time.time()
        try:
            atualiza_nomes()
            if casa is None:
                for a in rest("/ip/address?interface=LINK_UNIFIQUE"):
                    g = geo(a["address"].split("/")[0]); casa = {"lat": g["lat"], "lon": g["lon"], "cidade": g["cidade"]}
            if dia["data"] != time.strftime("%Y-%m-%d"):
                dia = {"data": time.strftime("%Y-%m-%d"), "paises": {}, "orgs": {}, "aparelhos": {}}
            conns = rest("/ip/firewall/connection?.proplist=.id,src-address,dst-address,protocol,orig-bytes,repl-bytes")
            ativos, vistos = {}, {}
            for c in conns:
                src = c.get("src-address", "").rsplit(":", 1)[0]; dst = c.get("dst-address", "").rsplit(":", 1)[0]
                if not privado(src) or privado(dst): continue
                b = int(c.get("orig-bytes", 0)) + int(c.get("repl-bytes", 0))
                delta = max(0, b - ultimo.get(c[".id"], 0)) if c[".id"] in ultimo else b
                vistos[c[".id"]] = b
                g = geo(dst); quem = nomes.get(src, src)
                k = dst
                d = ativos.setdefault(k, {"ip": dst, **g, "conexoes": 0, "bytes": 0, "aparelhos": []})
                d["conexoes"] += 1; d["bytes"] += b
                if quem not in d["aparelhos"]: d["aparelhos"].append(quem)
                for chave, nome in (("paises", g["pais"]), ("orgs", g["org"]), ("aparelhos", quem)):
                    dia[chave][nome] = dia[chave].get(nome, 0) + delta
            ultimo = vistos
            top = lambda m, n: sorted(([k, v] for k, v in m.items()), key=lambda x: -x[1])[:n]
            saida = {"atualizado": time.strftime("%H:%M:%S"), "casa": casa,
                     "destinos": sorted(ativos.values(), key=lambda x: -x["bytes"])[:300],
                     "hoje": {"paises": top(dia["paises"], 15), "orgs": top(dia["orgs"], 15), "aparelhos": top(dia["aparelhos"], 15)}}
            with atq_lock:
                saida["ataques"] = {"total": atq["total"], "recentes": list(atq["recentes"]),
                                    "paises": top(atq["paises"], 10), "portas": top(atq["portas"], 10)}
            tmp = OUT + ".tmp"
            with open(tmp, "w") as f: json.dump(saida, f, ensure_ascii=False)
            os.replace(tmp, OUT)
        except Exception as e:
            print("erro:", e, flush=True)
        time.sleep(max(1, INTERVALO - (time.time() - t0)))

if __name__ == "__main__":
    threading.Thread(target=escuta_ataques, daemon=True).start()
    main()
