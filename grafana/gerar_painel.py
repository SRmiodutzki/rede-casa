#!/usr/bin/env python3
"""Gera o painel "Casa - Rede" do Grafana (lê direto o banco do Zabbix, só leitura)."""
import json, sys

DS = {"type": "mysql", "uid": "zabbix-db"}
_id = [0]

def nid():
    _id[0] += 1
    return _id[0]

def ultimo(itemid, uint=False):
    tab = "history_uint" if uint else "history"
    return (f"SELECT clock AS time, value FROM {tab} WHERE itemid={itemid} "
            f"AND clock > UNIX_TIMESTAMP()-86400 ORDER BY clock DESC LIMIT 1")

def serie(itemid, nome, uint=False):
    tab = "history_uint" if uint else "history"
    return (f"SELECT clock AS time, value AS \"{nome}\" FROM {tab} "
            f"WHERE itemid={itemid} AND $__unixEpochFilter(clock) ORDER BY clock")

def alvo(sql, ref="A", fmt="time_series"):
    return {"refId": ref, "datasource": DS, "rawQuery": True, "editorMode": "code", "format": fmt, "rawSql": sql}

def stat(titulo, sql, x, y, w=3, unit="none", cores=None, mapas=None, dec=None):
    p = {"id": nid(), "type": "stat", "title": titulo, "datasource": DS,
         "gridPos": {"x": x, "y": y, "w": w, "h": 4}, "targets": [alvo(sql, fmt="table")],
         "options": {"reduceOptions": {"calcs": ["lastNotNull"], "fields": "/^value$/"},
                     "colorMode": "background", "graphMode": "none", "textMode": "value"},
         "fieldConfig": {"defaults": {"unit": unit, "color": {"mode": "thresholds"},
                                      "thresholds": {"mode": "absolute", "steps": cores or [{"color": "blue", "value": None}]}},
                         "overrides": []}}
    if mapas:
        p["fieldConfig"]["defaults"]["mappings"] = mapas
    if dec is not None:
        p["fieldConfig"]["defaults"]["decimals"] = dec
    return p

def ts(titulo, alvos, x, y, w=12, h=8, unit="none", extra=None):
    p = {"id": nid(), "type": "timeseries", "title": titulo, "datasource": DS,
         "gridPos": {"x": x, "y": y, "w": w, "h": h}, "targets": alvos,
         "options": {"legend": {"displayMode": "list", "placement": "bottom"}, "tooltip": {"mode": "multi"}},
         "fieldConfig": {"defaults": {"unit": unit, "custom": {"fillOpacity": 12, "lineWidth": 1, "showPoints": "never"}},
                         "overrides": []}}
    if extra:
        p["fieldConfig"]["defaults"].update(extra)
    return p

def linha(titulo, y):
    return {"id": nid(), "type": "row", "title": titulo, "collapsed": False, "gridPos": {"x": 0, "y": y, "w": 24, "h": 1}, "panels": []}

VERDE, AMARELO, VERMELHO = "green", "yellow", "red"
sim_nao_bom1 = [{"type": "value", "options": {"1": {"text": "Ligado", "color": VERDE}, "0": {"text": "DESLIGADO", "color": VERMELHO}}}]
sim_nao_bom0 = [{"type": "value", "options": {"0": {"text": "Não", "color": VERDE}, "1": {"text": "SIM", "color": VERMELHO}}}]

DISP = ("SELECT h.clock AS time, REPLACE(REPLACE(i.name,'Consumo ',''),': {s} Mbps','') AS metric, h.value "
        "FROM history h JOIN items i ON i.itemid=h.itemid WHERE i.key_ LIKE 'rb.kid.{k}[%' "
        "AND $__unixEpochFilter(h.clock) ORDER BY h.clock")
TOPO = ("SELECT REPLACE(REPLACE(i.name,'Consumo ',''),': download Mbps','') AS aparelho, AVG(h.value) AS media "
        "FROM history h JOIN items i ON i.itemid=h.itemid WHERE i.key_ LIKE 'rb.kid.down[%' "
        "AND $__unixEpochFilter(h.clock) GROUP BY i.name ORDER BY media DESC")
PROB = ("SELECT CONVERT_TZ(FROM_UNIXTIME(p.clock), @@session.time_zone, '+00:00') AS desde, p.name AS problema, "
        "ELT(p.severity+1,'info','info','aviso','média','alta','desastre') AS gravidade "
        "FROM problem p WHERE p.source=0 AND p.object=0 AND p.r_eventid IS NULL ORDER BY p.clock DESC LIMIT 20")

y = 0
painel = []
painel.append(linha("Agora", y)); y += 1
painel += [
    stat("↓ Download agora", ultimo(50949), 0, y, unit="Mbps", dec=1),
    stat("↑ Upload agora", ultimo(50950), 3, y, unit="Mbps", dec=1),
    stat("Latência Google", ultimo(50956), 6, y, unit="ms", dec=0,
         cores=[{"color": VERDE, "value": None}, {"color": AMARELO, "value": 40}, {"color": VERMELHO, "value": 100}]),
    stat("Anúncios bloqueados hoje", ultimo(51073, True), 9, y, cores=[{"color": "purple", "value": None}]),
    stat("% DNS bloqueado", ultimo(51076), 12, y, unit="percent", dec=1, cores=[{"color": "purple", "value": None}]),
    stat("Tentativas barradas hoje", ultimo(51145, True), 15, y,
         cores=[{"color": VERDE, "value": None}, {"color": AMARELO, "value": 2000}, {"color": VERMELHO, "value": 10000}]),
    stat("Firewall do Pi", ultimo(51138, True), 18, y, mapas=sim_nao_bom1),
    stat("SSH aceita senha?", ultimo(51139, True), 21, y, mapas=sim_nao_bom0),
]
y += 4
painel.append(linha("Internet (fibra 800 Mbps)", y)); y += 1
painel.append(ts("Internet: download e upload", [alvo(serie(50949, "Download")), alvo(serie(50950, "Upload"), "B")],
                 0, y, w=16, unit="Mbps",
                 extra={"thresholds": {"mode": "absolute", "steps": [{"color": "transparent", "value": None}, {"color": "red", "value": 800}]},
                        "custom": {"fillOpacity": 12, "lineWidth": 1, "showPoints": "never", "thresholdsStyle": {"mode": "dashed"}}}))
painel.append(ts("Latência (ms)", [alvo(serie(50956, "Google")), alvo(serie(50955, "Cloudflare"), "B"),
                                   alvo(serie(50957, "DNS do Pi"), "C")], 16, y, w=8, unit="ms"))
y += 8
# Teste de velocidade: o Pi roda speedtest a cada 2 h (cron) e o Zabbix guarda o resultado
def media_dias(itemid, dias, fn="AVG"):
    return (f"SELECT UNIX_TIMESTAMP() AS time, {fn}(value) AS value FROM history "
            f"WHERE itemid={itemid} AND clock > UNIX_TIMESTAMP()-{dias}*86400")

VEL = [{"color": VERMELHO, "value": None}, {"color": AMARELO, "value": 100}, {"color": VERDE, "value": 150}]
painel.append(linha("Teste de velocidade (a cada 2 h, medido pelo Pi)", y)); y += 1
painel += [
    stat("↓ Último teste", ultimo(51011), 0, y, w=4, unit="Mbps", dec=0, cores=VEL),
    stat("↑ Último teste", ultimo(51012), 4, y, w=4, unit="Mbps", dec=0,
         cores=[{"color": VERMELHO, "value": None}, {"color": AMARELO, "value": 50}, {"color": VERDE, "value": 100}]),
    stat("Ping do teste", ultimo(51013), 8, y, w=4, unit="ms", dec=0,
         cores=[{"color": VERDE, "value": None}, {"color": AMARELO, "value": 30}, {"color": VERMELHO, "value": 80}]),
    stat("↓ Média 7 dias", media_dias(51011, 7), 12, y, w=4, unit="Mbps", dec=0, cores=VEL),
    stat("↓ Pior dos 7 dias", media_dias(51011, 7, "MIN"), 16, y, w=4, unit="Mbps", dec=0, cores=VEL),
    stat("↑ Média 7 dias", media_dias(51012, 7), 20, y, w=4, unit="Mbps", dec=0,
         cores=[{"color": VERMELHO, "value": None}, {"color": AMARELO, "value": 50}, {"color": VERDE, "value": 100}]),
]
y += 4
_vel = ts("Histórico dos testes (cada ponto = 1 teste)", [alvo(serie(51011, "Download")), alvo(serie(51012, "Upload"), "B")],
          0, y, w=24, h=7, unit="Mbps",
          extra={"custom": {"fillOpacity": 8, "lineWidth": 2, "showPoints": "always", "pointSize": 6,
                            "spanNulls": True, "lineInterpolation": "linear"}})
_vel["timeFrom"] = "7d"
painel.append(_vel)
y += 7
painel.append(linha("Aparelhos", y)); y += 1
painel.append(ts("Download por aparelho", [alvo(DISP.format(s="download", k="down"))], 0, y, w=16, unit="Mbps"))
painel.append({"id": nid(), "type": "bargauge", "title": "Quem mais baixou (média no período)", "datasource": DS,
               "gridPos": {"x": 16, "y": y, "w": 8, "h": 8}, "targets": [alvo(TOPO, fmt="table")],
               "options": {"orientation": "horizontal", "displayMode": "gradient", "showUnfilled": True,
                           "reduceOptions": {"calcs": [], "fields": "/^media$/", "values": True}},
               "fieldConfig": {"defaults": {"unit": "Mbps", "decimals": 2, "color": {"mode": "continuous-GrYlRd"}}, "overrides": []}})
y += 8
painel.append(ts("Upload por aparelho", [alvo(DISP.format(s="upload", k="up"))], 0, y, w=24, h=7, unit="Mbps"))
y += 7
painel.append(linha("Equipamentos e segurança", y)); y += 1
painel.append(ts("CPU (%)", [alvo(serie(42269, "Raspberry Pi")), alvo(serie(50843, "RB3011 núcleo 1"), "B"),
                             alvo(serie(50842, "RB3011 núcleo 2"), "C")], 0, y, w=8, unit="percent"))
painel.append(ts("Temperatura (°C)", [alvo(serie(50850, "RB3011")), alvo(serie(50918, "ONU (óptico)"), "B")], 8, y, w=8, unit="celsius"))
painel.append(ts("Tentativas barradas na RB (acumulado do dia)", [alvo(serie(51145, "Barradas", True))], 16, y, w=8))
y += 8
painel.append({"id": nid(), "type": "table", "title": "Problemas abertos no Zabbix", "datasource": DS,
               "gridPos": {"x": 0, "y": y, "w": 24, "h": 6}, "targets": [alvo(PROB, fmt="table")],
               "options": {"showHeader": True}, "fieldConfig": {"defaults": {}, "overrides": []}})

dash = {"uid": "casa-rede", "title": "Casa - Rede", "tags": ["casa", "zabbix"], "timezone": "browser",
        "refresh": "1m", "time": {"from": "now-24h", "to": "now"}, "schemaVersion": 39, "editable": True,
        "panels": painel}
json.dump(dash, sys.stdout, ensure_ascii=False, indent=1)
