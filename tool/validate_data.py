import json
import os
import sys

DATA = 'assets/data'

def is_str_or_none(v):
    return v is None or isinstance(v, str)

def is_int_or_none(v):
    return v is None or isinstance(v, int)

def is_num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)

errors = []

def err(msg):
    errors.append(msg)

# ---- global index.json (mirrors CountryIndexEntry.fromJson) ----
with open(os.path.join(DATA, 'index.json'), encoding='utf-8') as f:
    global_index = json.load(f)

if not isinstance(global_index, list):
    err('global index.json is not a list')

global_iso2s = set()
for entry in global_index:
    for req in ('iso2', 'iso3', 'name'):
        if not isinstance(entry.get(req), str):
            err(f'global index entry missing/invalid required str field {req}: {entry}')
    for opt in ('native_name', 'name_fa', 'region', 'emoji'):
        if not is_str_or_none(entry.get(opt)):
            err(f'global index entry field {opt} not str/null: {entry}')
    for reqint in ('states_count', 'cities_count'):
        if not isinstance(entry.get(reqint), int):
            err(f'global index entry field {reqint} not int: {entry}')
    global_iso2s.add(entry['iso2'])

country_dirs = sorted(
    d for d in os.listdir(os.path.join(DATA, 'countries'))
    if os.path.isdir(os.path.join(DATA, 'countries', d))
)

if set(country_dirs) != global_iso2s:
    only_in_global = global_iso2s - set(country_dirs)
    only_in_dirs = set(country_dirs) - global_iso2s
    if only_in_global:
        err(f'ISO2 in global index but no folder: {only_in_global}')
    if only_in_dirs:
        err(f'folder exists but not in global index: {only_in_dirs}')

total_states_checked = 0
total_cities_checked = 0
total_states_from_global_index = sum(e['states_count'] for e in global_index)
total_cities_from_global_index = sum(e['cities_count'] for e in global_index)

for iso2 in country_dirs:
    country_dir = os.path.join(DATA, 'countries', iso2)
    idx_path = os.path.join(country_dir, 'index.json')
    if not os.path.isfile(idx_path):
        err(f'{iso2}: missing index.json')
        continue
    with open(idx_path, encoding='utf-8') as f:
        cidx = json.load(f)

    # ---- mirrors CountryIndex.fromJson ----
    for req_str in ('iso2', 'iso3', 'name'):
        if not isinstance(cidx.get(req_str), str):
            err(f'{iso2}: country index field {req_str} not str')
    if not isinstance(cidx.get('id'), int):
        err(f'{iso2}: country index field id not int')
    for opt in ('native_name', 'name_fa', 'capital', 'region', 'subregion', 'emoji'):
        if not is_str_or_none(cidx.get(opt)):
            err(f'{iso2}: country index field {opt} not str/null')
    if not isinstance(cidx.get('states'), list):
        err(f'{iso2}: country index field states not a list')
        continue

    states_dir = os.path.join(country_dir, 'states')
    listed_state_files = set(os.listdir(states_dir)) if os.path.isdir(states_dir) else set()
    referenced_keys = set()

    for s in cidx['states']:
        # ---- mirrors StateIndexEntry.fromJson ----
        if not isinstance(s.get('key'), str):
            err(f'{iso2}: state entry missing str key: {s}')
            continue
        if not is_int_or_none(s.get('id')):
            err(f'{iso2}/{s["key"]}: state entry id not int/null')
        if not is_str_or_none(s.get('name')):
            err(f'{iso2}/{s["key"]}: state entry name not str/null')
        if not is_str_or_none(s.get('native_name')):
            err(f'{iso2}/{s["key"]}: state entry native_name not str/null')
        if not isinstance(s.get('cities_count'), int):
            err(f'{iso2}/{s["key"]}: state entry cities_count not int')
        bbox = s.get('bbox')
        if bbox is not None:
            for f_ in ('min_lat', 'max_lat', 'min_lng', 'max_lng'):
                if not is_num(bbox.get(f_)):
                    err(f'{iso2}/{s["key"]}: bbox field {f_} not numeric')

        referenced_keys.add(s['key'])
        state_file = os.path.join(states_dir, f'{s["key"]}.json')
        if not os.path.isfile(state_file):
            err(f'{iso2}/{s["key"]}: referenced state file missing: {state_file}')
            continue

        with open(state_file, encoding='utf-8') as f:
            sdata = json.load(f)

        # ---- mirrors StateProvince.fromJson ----
        if not is_int_or_none(sdata.get('id')):
            err(f'{iso2}/{s["key"]}: state file id not int/null')
        if not is_str_or_none(sdata.get('name')):
            err(f'{iso2}/{s["key"]}: state file name not str/null')
        if not is_str_or_none(sdata.get('native_name')):
            err(f'{iso2}/{s["key"]}: state file native_name not str/null')
        cities = sdata.get('cities')
        if not isinstance(cities, list):
            err(f'{iso2}/{s["key"]}: state file cities not a list')
            continue

        if len(cities) != s['cities_count']:
            err(f'{iso2}/{s["key"]}: cities_count mismatch: index says {s["cities_count"]}, file has {len(cities)}')

        total_states_checked += 1
        total_cities_checked += len(cities)

        for c in cities:
            # ---- mirrors City.fromJson ----
            if not isinstance(c.get('id'), int):
                err(f'{iso2}/{s["key"]}: city id not int: {c}')
            if not isinstance(c.get('name'), str):
                err(f'{iso2}/{s["key"]}: city name not str: {c}')
            if not is_str_or_none(c.get('native_name')):
                err(f'{iso2}/{s["key"]}: city native_name not str/null: {c}')
            loc = c.get('location')
            if not isinstance(loc, dict) or not is_num(loc.get('lat')) or not is_num(loc.get('lng')):
                err(f'{iso2}/{s["key"]}: city location invalid: {c}')
            if not is_num(c.get('qibla_rotation')):
                err(f'{iso2}/{s["key"]}: city qibla_rotation not numeric: {c}')
            if not is_int_or_none(c.get('elevation')):
                err(f'{iso2}/{s["key"]}: city elevation not int/null: {c}')
            if not is_int_or_none(c.get('population')):
                err(f'{iso2}/{s["key"]}: city population not int/null: {c}')
            if not is_str_or_none(c.get('timezone')):
                err(f'{iso2}/{s["key"]}: city timezone not str/null: {c}')

    orphan_files = {f for f in listed_state_files if f.endswith('.json')} - {f'{k}.json' for k in referenced_keys}
    if orphan_files:
        err(f'{iso2}: orphan state files not referenced by index: {orphan_files}')

print(f'checked {len(country_dirs)} countries, {total_states_checked} states, {total_cities_checked} cities')
print(f'global index totals -> states: {total_states_from_global_index}, cities: {total_cities_from_global_index}')

if total_states_checked != total_states_from_global_index:
    err(f'TOTAL state count mismatch: checked {total_states_checked} vs global index says {total_states_from_global_index}')
if total_cities_checked != total_cities_from_global_index:
    err(f'TOTAL city count mismatch: checked {total_cities_checked} vs global index says {total_cities_from_global_index}')

if errors:
    print(f'\n{len(errors)} ERRORS FOUND:')
    for e in errors[:50]:
        print(' -', e)
    sys.exit(1)
else:
    print('\nAll checks passed - data matches Dart model expectations exactly.')
