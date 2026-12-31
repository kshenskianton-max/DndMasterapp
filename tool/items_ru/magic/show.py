import json, sys
k = int(sys.argv[1])
d = json.load(open('assets/data/srd_items.json'))
m = [x for x in d if x['kind'] == 'magic']
for x in m[k*40:(k+1)*40]:
    print(f"## {x['id']} | {x['name']}")
    for p in x['desc']:
        print(p)
