#!/usr/bin/env python3
import base64
import json
import os
import pathlib
import urllib.request
import urllib.error

home = pathlib.Path.home()
key_file = home / '.pushbullet-api-key'
key = os.environ.get('PUSHBULLET_API_KEY')
if not key and key_file.exists():
    key = key_file.read_text().strip()
if not key:
    raise SystemExit('Pushbullet API key not found (set PUSHBULLET_API_KEY or create ~/.pushbullet-api-key)')
headers = {'Access-Token': key, 'Content-Type': 'application/json'}

url_devices = 'https://api.pushbullet.com/v2/devices'
try:
    req = urllib.request.Request(url_devices, headers=headers)
    with urllib.request.urlopen(req) as resp:
        devices = json.load(resp).get('devices', [])
except urllib.error.HTTPError as exc:
    raise SystemExit(f'failed to fetch devices: {exc.code} {exc.read().decode()}')

send_url = 'https://api.pushbullet.com/v2/pushes'
body = 'Hello World'
title = 'SAM'
sent = []
for dev in devices:
    if not dev.get('active'):
        continue
    iden = dev.get('iden')
    if not iden:
        continue
    nickname = dev.get('nickname') or '<unnamed>'
    payload = {'type': 'note', 'title': title, 'body': body, 'device_iden': iden}
    data = json.dumps(payload).encode()
    try:
        req = urllib.request.Request(send_url, data=data, headers=headers, method='POST')
        with urllib.request.urlopen(req):
            pass
    except urllib.error.HTTPError as exc:
        raise SystemExit(f'failed to send to {nickname}: {exc.code} {exc.read().decode()}')
    sent.append((nickname, iden))

if not sent:
    print('no active devices to send to')
else:
    print("pushed 'Hello World' to the following devices:")
    for nick, iden in sent:
        print(f'- {nick} (iden: {iden})')
