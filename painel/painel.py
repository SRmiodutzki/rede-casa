#!/usr/bin/env python3
"""API do painel /rede: lista aparelhos e corta/libera internet (address-list SEM_INTERNET no RB).
Só aceita quem tem sessão válida no Zabbix. Escuta em 127.0.0.1:8091 (nginx faz o proxy de /rede/api/)."""
import json, base64, ipaddress, urllib.request, urllib.parse, http.server, re

CONF = dict(l.strip().split("=", 1) for l in open("/etc/destinos.conf") if "=" in l)
RB = CONF["RB_URL"] + "/rest"
AUTH = "Basic " + base64.b64encode(f"{CONF['PAINEL_USER']}:{CONF['PAINEL_PASS']}".encode()).decode()
LISTA = "SEM_INTERNET"
REDES = [ipaddress.ip_network("192.168.10.0/24"), ipaddress.ip_network("192.168.20.0/24")]
PROTEGIDOS = {"192.168.10.1", "192.168.20.1", "192.168.10.250", "192.168.20.250"}

def rb(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(RB + path, data=data, method=method, headers={"Authorization": AUTH, "Content-Type": "application/json"})
    with urllib.request.urlopen(r, timeout=15) as resp:
        t = resp.read(); return json.loads(t) if t else None

def zabbix_ok(headers):
    sid = None
    a = headers.get("Authorization", "")
    if a.startswith("Bearer "): sid = a[7:].strip()
    if not sid:
        m = re.search(r"zbx_session=([^;]+)", headers.get("Cookie", ""))
        if m:
            try: sid = json.loads(base64.b64decode(urllib.parse.unquote(m.group(1)) + "==")).get("sessionid")
            except Exception: sid = None
    if not sid or not re.fullmatch(r"[0-9a-f]{32,64}", sid): return False
    body = json.dumps({"jsonrpc": "2.0", "method": "user.checkAuthentication", "params": {"sessionid": sid}, "id": 1}).encode()
    r = urllib.request.Request("http://127.0.0.1/api_jsonrpc.php", data=body, headers={"Content-Type": "application/json-rpc"})
    try: return "result" in json.load(urllib.request.urlopen(r, timeout=10))
    except Exception: return False

def ip_valido(ip):
    try: a = ipaddress.ip_address(ip)
    except ValueError: return False
    return any(a in n for n in REDES) and ip not in PROTEGIDOS

def aparelhos():
    leases = rb("GET", "/ip/dhcp-server/lease?.proplist=address,mac-address,comment,host-name,status,last-seen")
    bloq = {e["address"]: e[".id"] for e in rb("GET", f"/ip/firewall/address-list?list={LISTA}")}
    out = []
    for l in leases:
        ip = l.get("address", "")
        if not ip_valido(ip): continue
        nome = (l.get("comment") or l.get("host-name") or ip).replace("Fixo via Zabbix: ", "")
        out.append({"ip": ip, "nome": nome, "online": l.get("status") == "bound", "visto": l.get("last-seen", ""), "bloqueado": ip in bloq})
    return sorted(out, key=lambda x: (not x["online"], x["nome"].lower()))

def bloquear(ip, sim):
    atual = rb("GET", f"/ip/firewall/address-list?list={LISTA}&address={ip}")
    if sim and not atual:
        rb("PUT", "/ip/firewall/address-list", {"list": LISTA, "address": ip, "comment": "cortado pelo painel /rede"})
        ids = [c[".id"] for c in rb("GET", "/ip/firewall/connection?.proplist=.id,src-address") if c.get("src-address", "").rsplit(":", 1)[0] == ip]
        for i in ids:   # derruba conexões já abertas (fasttrack) para o corte ser imediato
            try: rb("POST", "/ip/firewall/connection/remove", {".id": i})
            except Exception: pass
    if not sim:
        for e in atual: rb("DELETE", f"/ip/firewall/address-list/{e['.id']}")

class H(http.server.BaseHTTPRequestHandler):
    def responde(self, code, obj):
        b = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json; charset=utf-8"); self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        if not zabbix_ok(self.headers): return self.responde(401, {"erro": "faça login no Zabbix"})
        if self.path.rstrip("/") == "/aparelhos": return self.responde(200, aparelhos())
        self.responde(404, {"erro": "não existe"})
    def do_POST(self):
        if not zabbix_ok(self.headers): return self.responde(401, {"erro": "faça login no Zabbix"})
        if self.path.rstrip("/") != "/bloquear": return self.responde(404, {"erro": "não existe"})
        try:
            n = min(int(self.headers.get("Content-Length", 0)), 2000)
            d = json.loads(self.rfile.read(n) or b"{}"); ip = str(d.get("ip", "")); sim = bool(d.get("bloquear"))
        except Exception: return self.responde(400, {"erro": "pedido inválido"})
        if not ip_valido(ip): return self.responde(400, {"erro": "IP não permitido"})
        try: bloquear(ip, sim); self.responde(200, {"ok": True, "ip": ip, "bloqueado": sim})
        except Exception as e: self.responde(502, {"erro": "RB: " + str(e)[:200]})
    def log_message(self, fmt, *a): print("painel:", self.address_string(), fmt % a, flush=True)

if __name__ == "__main__":
    http.server.ThreadingHTTPServer(("127.0.0.1", 8091), H).serve_forever()
