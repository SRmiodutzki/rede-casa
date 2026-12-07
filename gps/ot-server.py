#!/usr/bin/env python3
"""Receptor OwnTracks (modo HTTP) + mapa, v2. Roda como usuario comum na porta 8085.
- usuarios: ~/.owntracks.env  (usuario:senha:Nome:cor)
- historico: ~/owntracks/hist/<usuario>/<AAAA-MM-DD>.jsonl  (30 dias)
- lugares:   ~/owntracks/places.json   (avisos de chegou/saiu)
- eventos:   ~/owntracks/events.jsonl
- ntfy:      ~/.owntracks-ntfy.json {"url": "...", "auth": "Bearer tk_..." ou "Basic ..."}
"""
import base64, json, math, os, threading, time, urllib.parse, urllib.request
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

HOME = os.path.expanduser("~")
BASE = os.path.join(HOME, "owntracks")
HIST = os.path.join(BASE, "hist")
DATA = os.path.join(BASE, "data.json")
PLACES = os.path.join(BASE, "places.json")
EVENTS = os.path.join(BASE, "events.jsonl")
PAGE = os.path.join(BASE, "mapa.html")
ENV = os.path.join(HOME, ".owntracks.env")
NTFY = os.path.join(HOME, ".owntracks-ntfy.json")
KEEP_DAYS = 30
MAX_ACC = 300          # ignora posicoes com precisao pior que isso (m)
STOP_R = 100           # raio para considerar "parado" (m)
STOP_MIN = 10 * 60     # tempo minimo parado (s)
FENCE_HYST = 50        # folga ao sair de um lugar (m)
PORT = 8085

lock = threading.Lock()


def rjson(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except Exception:
        return default


def wjson(path, obj):
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(obj, f, separators=(",", ":"), ensure_ascii=False)
    os.replace(tmp, path)


def decrypt_ot(user, b64):
    """OwnTracks payload criptografado (libsodium secretbox). Chaves em ~/.owntracks-keys.json"""
    try:
        import base64
        from nacl.secret import SecretBox
        keys = json.load(open(os.path.join(HOME, ".owntracks-keys.json")))
        k = keys[user].encode()[:32].ljust(32, b"\0")
        raw = base64.b64decode(b64)
        return json.loads(SecretBox(k).decrypt(raw[24:], raw[:24]))
    except Exception:
        return None

def load_users():
    users = {}
    with open(ENV) as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            u, p, nome, cor = (line.split(":") + ["", "", ""])[:4]
            users[u] = {"pass": p, "nome": nome or u, "cor": cor or "#3498DB"}
    return users


def dist(a_lat, a_lon, b_lat, b_lon):
    r = 6371000
    p1, p2 = math.radians(a_lat), math.radians(b_lat)
    dp, dl = p2 - p1, math.radians(b_lon - a_lon)
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(h))


def day_of(ts):
    return time.strftime("%Y-%m-%d", time.localtime(ts))


def read_day(user, day):
    pts = []
    try:
        with open(os.path.join(HIST, user, day + ".jsonl")) as f:
            for line in f:
                try:
                    pts.append(json.loads(line))
                except Exception:
                    pass
    except FileNotFoundError:
        pass
    return sorted(pts, key=lambda p: p[2])


def find_stops(pts, now=None):
    """pts = [lat, lon, tst, acc, ...] -> lista de paradas"""
    out, i, n = [], 0, len(pts)
    while i < n:
        lat0, lon0 = pts[i][0], pts[i][1]
        j = i + 1
        while j < n and dist(lat0, lon0, pts[j][0], pts[j][1]) <= STOP_R:
            j += 1
        ongoing = j >= n
        start = pts[i][2]
        end = pts[j][2] if not ongoing else (now if now else pts[j - 1][2])
        if end - start >= STOP_MIN:
            grp = pts[i:j]
            out.append({"lat": sum(p[0] for p in grp) / len(grp), "lon": sum(p[1] for p in grp) / len(grp),
                        "start": start, "end": end, "ongoing": ongoing and bool(now)})
        i = j
    return out


def place_name(lat, lon, places):
    for p in places:
        if dist(lat, lon, p["lat"], p["lon"]) <= p["r"]:
            return p["name"]
    return None


def notify(title, msg, tags):
    cfg = rjson(NTFY, None)
    if not cfg or not cfg.get("url"):
        return

    def go():
        try:
            h = {"Title": title.encode("utf-8").decode("latin-1", "ignore"), "Tags": tags}
            if cfg.get("auth"):
                h["Authorization"] = cfg["auth"]
            urllib.request.urlopen(urllib.request.Request(cfg["url"], msg.encode(), h), timeout=10)
        except Exception as e:
            print("ntfy falhou:", e, flush=True)
    threading.Thread(target=go, daemon=True).start()


def check_fences(user, p, state):
    if (p.get("acc") or 0) > 150:
        return
    places = rjson(PLACES, [])
    inside = set(state.get("inside", []))
    nome = load_users().get(user, {}).get("nome", user)
    for pl in places:
        d = dist(p["lat"], p["lon"], pl["lat"], pl["lon"])
        if pl["id"] not in inside and d <= pl["r"]:
            inside.add(pl["id"]); ev = "chegou"
        elif pl["id"] in inside and d > pl["r"] + FENCE_HYST:
            inside.discard(pl["id"]); ev = "saiu"
        else:
            continue
        e = {"t": p["tst"], "user": user, "nome": nome, "ev": ev, "lugar": pl["name"]}
        with open(EVENTS, "a") as f:
            f.write(json.dumps(e, ensure_ascii=False) + "\n")
        hora = time.strftime("%H:%M", time.localtime(p["tst"]))
        notify(f"{nome} {ev} {'em' if ev == 'chegou' else 'de'} {pl['name']}",
               f"{hora} - {nome} {ev} {'em' if ev == 'chegou' else 'de'} {pl['name']}",
               "house" if ev == "chegou" else "walking")
    state["inside"] = sorted(inside & {pl["id"] for pl in places})


def prune():
    lim = day_of(time.time() - KEEP_DAYS * 86400)
    for u in os.listdir(HIST):
        for fn in os.listdir(os.path.join(HIST, u)):
            if fn[:10] < lim:
                os.remove(os.path.join(HIST, u, fn))


def migrate():
    """v1 guardava a trilha no data.json -> passa para os arquivos por dia"""
    d = rjson(DATA, {})
    for u, v in d.items():
        tr = v.pop("track", None)
        if tr:
            os.makedirs(os.path.join(HIST, u), exist_ok=True)
            for t in tr:
                with open(os.path.join(HIST, u, day_of(t[2]) + ".jsonl"), "a") as f:
                    f.write(json.dumps([t[0], t[1], t[2], None]) + "\n")
    wjson(DATA, d)
    return d


os.makedirs(HIST, exist_ok=True)
data = migrate()
last_prune = 0


class H(BaseHTTPRequestHandler):
    server_version = "casa-gps"

    def log_message(self, fmt, *a):
        pass

    def auth(self):
        h = self.headers.get("Authorization", "")
        if not h.startswith("Basic "):
            return None
        try:
            u, p = base64.b64decode(h[6:]).decode().split(":", 1)
        except Exception:
            return None
        users = load_users()
        return u if u in users and users[u]["pass"] == p else None

    def deny(self):
        self.send_response(401)
        self.send_header("WWW-Authenticate", 'Basic realm="Casa GPS"')
        self.send_header("Content-Length", "0")
        self.end_headers()

    def send(self, code, body, ctype="application/json"):
        if not isinstance(body, (bytes, str)):
            body = json.dumps(body, ensure_ascii=False)
        b = body.encode() if isinstance(body, str) else body
        self.send_response(code)
        self.send_header("Content-Type", ctype + "; charset=utf-8")
        self.send_header("Content-Length", str(len(b)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(b)

    def body(self):
        n = int(self.headers.get("Content-Length") or 0)
        try:
            return json.loads(self.rfile.read(min(n, 65536)) or b"{}")
        except Exception:
            return None

    def do_GET(self):
        if not self.auth():
            return self.deny()
        url = urllib.parse.urlparse(self.path)
        q = dict(urllib.parse.parse_qsl(url.query))
        users = load_users()
        if url.path in ("/", "/index.html"):
            with open(PAGE, "rb") as f:
                return self.send(200, f.read(), "text/html")
        if url.path == "/api/last":
            with lock:
                out = [{"user": u, "nome": users.get(u, {}).get("nome", u), "cor": users.get(u, {}).get("cor", "#999"),
                        "last": v.get("last")} for u, v in data.items()]
            return self.send(200, {"now": int(time.time()), "devices": out})
        if url.path == "/api/day":
            day = q.get("date") or day_of(time.time())
            now = int(time.time())
            places = rjson(PLACES, [])
            out = []
            for u in sorted(os.listdir(HIST)):
                pts = [p for p in read_day(u, day) if (p[3] or 0) <= MAX_ACC]
                st = find_stops(pts, now if day == day_of(now) else None)
                for s in st:
                    s["lugar"] = place_name(s["lat"], s["lon"], places)
                info = users.get(u, {"nome": u, "cor": "#999"})
                out.append({"user": u, "nome": info["nome"], "cor": info["cor"],
                            "track": [[p[0], p[1], p[2]] for p in pts], "stops": st})
            return self.send(200, {"date": day, "now": now, "devices": out})
        if url.path == "/api/days":
            days = set()
            for u in os.listdir(HIST):
                days.update(fn[:10] for fn in os.listdir(os.path.join(HIST, u)))
            return self.send(200, sorted(days, reverse=True))
        if url.path == "/api/places":
            return self.send(200, rjson(PLACES, []))
        if url.path == "/api/events":
            try:
                with open(EVENTS) as f:
                    ev = [json.loads(l) for l in f.readlines()[-50:]]
            except FileNotFoundError:
                ev = []
            return self.send(200, ev[::-1])
        self.send(404, "{}")

    def do_POST(self):
        u = self.auth()
        if not u:
            return self.deny()
        url = urllib.parse.urlparse(self.path)
        msg = self.body()
        if msg is None:
            return self.send(400, "[]")
        if msg.get("_type") == "encrypted":
            msg = decrypt_ot(u, msg.get("data", ""))
            if msg is None:
                return self.send(400, "[]")
        if url.path == "/api/places":
            with lock:
                places = rjson(PLACES, [])
                if msg.get("delete"):
                    places = [p for p in places if p["id"] != msg["delete"]]
                else:
                    try:
                        places.append({"id": "p%d" % int(time.time() * 1000), "name": str(msg["name"])[:40],
                                       "lat": float(msg["lat"]), "lon": float(msg["lon"]),
                                       "r": max(50, min(2000, int(msg.get("r") or 150)))})
                    except Exception:
                        return self.send(400, {"erro": "dados invalidos"})
                wjson(PLACES, places)
            return self.send(200, places)
        # OwnTracks
        global last_prune
        if msg.get("_type") == "location" and "lat" in msg and "lon" in msg:
            p = {k: msg.get(k) for k in ("lat", "lon", "acc", "batt", "bs", "tst", "vel", "conn", "SSID")}
            p["tst"] = int(p.get("tst") or time.time())
            with lock:
                d = data.setdefault(u, {})
                if not d.get("last") or p["tst"] >= d["last"]["tst"]:
                    d["last"] = p
                    check_fences(u, p, d)
                os.makedirs(os.path.join(HIST, u), exist_ok=True)
                with open(os.path.join(HIST, u, day_of(p["tst"]) + ".jsonl"), "a") as f:
                    f.write(json.dumps([round(p["lat"], 6), round(p["lon"], 6), p["tst"], p.get("acc")]) + "\n")
                wjson(DATA, data)
                if time.time() - last_prune > 86400:
                    prune(); last_prune = time.time()
        self.send(200, "[]")


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", PORT), H).serve_forever()
