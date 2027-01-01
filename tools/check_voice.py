import json, re

voice = json.load(open('scripts/lines.json', encoding='utf8'))
lines = json.load(open('godot/data/lines.json', encoding='utf8'))

def key(who, text):
    h = 2166136261
    for c in who + '|' + text:
        h = ((h ^ ord(c)) * 16777619) & 0xFFFFFFFF
    n = h
    digs = '0123456789abcdefghijklmnopqrstuvwxyz'
    o = ''
    if n == 0:
        return '0'
    while n:
        o = digs[n % 36] + o
        n //= 36
    return o

who_map = {'g': 'guard', 'm': 'shop', 'a': 'adena', 's': 'elara', 'w': 'kai', 'o': 'elara', 'k': 'kitt', 't': 'voss'}
names = ['paedyn', 'kai', 'kitt', 'adena', 'elara', 'voss', 'guard', 'shop', 'narrator']

def candidates(w):
    if w == '':
        return ['narrator']
    if w in ('H', 'O'):
        return ['paedyn', 'kai']
    if w in who_map:
        return [who_map[w]]
    if w in names:
        return [w]
    return None

def check(raw, where, out):
    if '|' in raw:
        w, _, t = raw.partition('|')
        c = candidates(w)
        if c is None or len(t) < 4:
            return
        if not any(key(who, t) in voice for who in c):
            out.append((where, w, t[:70]))
    else:
        t = raw
        if len(t) < 4:
            return
        if key('narrator', t) not in voice:
            out.append((where, 'narrator', t[:70]))

missing = []
checked = 0
for k, arr in lines['talk'].items():
    for raw in arr:
        checked += 1
        check(raw, 'talk.' + k, missing)
for k in ['prologue', 'open', 'shut']:
    arr = lines[k]
    for raw in (arr if isinstance(arr, list) else [arr]):
        for part in (raw if isinstance(raw, list) else [raw]):
            pieces = str(part).split('|')
            for p in pieces:
                checked += 1
                check(p, k, missing)
for k, v in lines['endings'].items():
    checked += 1
    check(v, 'ending.' + k, missing)
g = open('godot/scripts/game.gd', encoding='utf8').read()
for lit in re.findall(r'"((?:[^"\\]|\\.)*)"', g):
    if '|' in lit and len(lit) > 6:
        t = lit.split('|', 1)[1]
        checked += 1
        if key('narrator', t) not in voice and key('paedyn', t) not in voice and key('kai', t) not in voice:
            missing.append(('game.gd', '?', t[:70]))
print('spoken strings checked', checked, 'missing voice keys', len(missing))
for m in missing:
    print(' ', m)
