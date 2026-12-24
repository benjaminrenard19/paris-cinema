# the app only gets the animals the user approved
import sys
ok=sys.argv[1].split(',')
s=open('Full.swift').read()
# the black cat all year round is made from the cat, so it is held back apart
if '🐈‍⬛' not in ok: s='\n'.join(l for l in s.split('\n') if 'known["🐈‍⬛"]' not in l)
print('\n'.join(l for l in s.split('\n') if not (l.startswith('            "') and ': Species(' in l and l.split('"')[1] not in ok)),end='')
