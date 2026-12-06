#!/usr/bin/env python3
"""Limpa dados sensiveis de um /export do RouterOS antes de publicar.
uso: ssh admin@RB '/export terse hide-sensitive' | python3 sanitizar.py > config/rb3011.rsc"""
import re, sys

t = sys.stdin.read()
regras = [
    (r"(# serial number = ).*", r"\1<REMOVIDO>"),
    (r"(# software id = ).*", r"\1<REMOVIDO>"),
    (r"(pppoe-client add .*?user=)\S+", r"\1<USUARIO_PPPOE>"),
    (r"(password=)\S+", r"\1<REMOVIDO>"),
    (r"\$2[aby]\$\d+\$[./A-Za-z0-9]{53}", "<HASH_REMOVIDO>"),
    (r"\\\$2[aby]\\\$\d+\\\$[./A-Za-z0-9]{53}", "<HASH_REMOVIDO>"),
    (r"(ssh-keys add .*?key=)\"[^\"]*\"", r'\1"<CHAVE_PUBLICA_REMOVIDA>"'),
    (r"(public-key=)\"?[A-Za-z0-9+/]{43}=\"?", r'\1"<CHAVE_REMOVIDA>"'),
    (r"(preshared-key=)\S+", r"\1<REMOVIDO>"),
    (r"(private-key=)\S+", r"\1<REMOVIDO>"),
    (r"(community add .*?name=)\S+", r"\1<COMUNIDADE_SNMP>"),
    (r"(trap-community=)\S+", r"\1<COMUNIDADE_SNMP>"),
    (r"[0-9a-f]{12}\.sn\.mynetname\.net", "<DDNS_MIKROTIK>"),
    (r"[a-z0-9-]+\.duckdns\.org", "<DOMINIO_APP>"),
    (r"client-id=\S+", "client-id=<REMOVIDO>"),
    (r"(NTFY_AUTH_USERS list=\S+ value=)\"[^\"]*\"", r'\1"<REMOVIDO>"'),
    (r"(token|secret|api-key)=\S+", r"\1=<REMOVIDO>"),
]
for a, b in regras:
    t = re.sub(a, b, t)
# MAC: mantem so o fabricante (3 primeiros octetos)
t = re.sub(r"\b([0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}):[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}\b", r"\1:XX:XX:XX", t)
# IP publico (qualquer IPv4 fora das faixas privadas/CGNAT/doc)
def ip(m):
    o = list(map(int, m.group(0).split(".")))
    priv = o[0] in (10, 127, 0, 255) or (o[0] == 172 and 16 <= o[1] <= 31) or (o[0] == 192 and o[1] == 168) \
        or (o[0] == 100 and 64 <= o[1] <= 127) or o[0] >= 224
    return m.group(0) if priv or m.group(0) in ("1.1.1.1", "8.8.8.8", "9.9.9.9") else "<IP_PUBLICO>"
t = re.sub(r"\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b", ip, t)
# nomes de pessoas em comentarios
for n, s in [("Valderia", "usuario-gps-2"), ("Valderi", "usuario-gps-1"), ("Allex", "Dono"), ("allex", "dono")]:
    t = t.replace(n, s).replace(n.lower(), s)
sys.stdout.write(t)
