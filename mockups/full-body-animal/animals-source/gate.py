# the app only gets the animals the user approved
import sys
ok=sys.argv[1].split(',')
s=open('Full.swift').read()
print('\n'.join(l for l in s.split('\n') if not (l.startswith('            "') and ': Species(' in l and l.split('"')[1] not in ok)),end='')
