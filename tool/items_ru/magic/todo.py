import glob, importlib.util, json, sys, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
done = set()
for f in sorted(glob.glob('b*.py')):
    spec = importlib.util.spec_from_file_location(f[:-3], f)
    mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
    done |= set(mod.D)
d = json.load(open('../../../assets/data/srd_items.json'))
m = [x for x in d if x['kind'] == 'magic' and x['id'] not in done]
limit = int(sys.argv[1]) if len(sys.argv) > 1 else 15000
out, size, n = [], 0, 0
for x in m:
    block = f"## {x['id']} | {x['name']}\n" + '\n'.join(x['desc']) + '\n'
    if size + len(block) > limit and n > 0:
        break
    out.append(block); size += len(block); n += 1
print(f'remaining={len(m)} shown={n}')
print(''.join(out))
