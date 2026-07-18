"""
Re-partitions the existing flat assets/data/countries/{ISO2}.json files
into assets/data/countries/{ISO2}/index.json (country meta + per-state
summary, WITHOUT city arrays) plus one small file per state under
assets/data/countries/{ISO2}/states/{key}.json (that state's cities only).

This does NOT touch the original raw sources / elevation matching - it
only re-shapes data that was already correctly computed, so it's safe to
run without numpy/scipy/network access.
"""
import json
import os
import glob
import shutil

SRC_DIR = 'assets/data/countries'          # flat {ISO2}.json files (input)
OUT_ROOT = 'assets/data/countries'         # same root - we add subfolders

def state_key(state_id):
    return str(state_id) if state_id is not None else '_none'

def compute_bbox(cities):
    lats = [c['location']['lat'] for c in cities]
    lngs = [c['location']['lng'] for c in cities]
    return {
        'min_lat': round(min(lats), 5),
        'max_lat': round(max(lats), 5),
        'min_lng': round(min(lngs), 5),
        'max_lng': round(max(lngs), 5),
    }

def main():
    files = sorted(glob.glob(os.path.join(SRC_DIR, '*.json')))
    print(f'found {len(files)} flat country files')

    total_states = 0
    total_cities = 0
    written_countries = 0

    for fn in files:
        with open(fn, encoding='utf-8') as f:
            country = json.load(f)

        iso2 = country['iso2']
        country_dir = os.path.join(OUT_ROOT, iso2)
        states_dir = os.path.join(country_dir, 'states')
        os.makedirs(states_dir, exist_ok=True)

        state_summaries = []
        for s in country['states']:
            key = state_key(s.get('id'))
            cities = s['cities']

            state_file_obj = {
                'id': s.get('id'),
                'name': s.get('name'),
                'native_name': s.get('native_name'),
                'cities': cities,
            }
            out_path = os.path.join(states_dir, f'{key}.json')
            with open(out_path, 'w', encoding='utf-8') as f:
                json.dump(state_file_obj, f, ensure_ascii=False, separators=(',', ':'))

            summary = {
                'key': key,
                'id': s.get('id'),
                'name': s.get('name'),
                'native_name': s.get('native_name'),
                'cities_count': len(cities),
            }
            if cities:
                summary['bbox'] = compute_bbox(cities)
            state_summaries.append(summary)

            total_states += 1
            total_cities += len(cities)

        # keep summaries sorted the same way the old file had them (already
        # sorted by name in build_data.py), nothing extra to do here.
        index_obj = {
            'id': country['id'],
            'iso2': country['iso2'],
            'iso3': country['iso3'],
            'name': country['name'],
            'native_name': country.get('native_name'),
            'name_fa': country.get('name_fa'),
            'capital': country.get('capital'),
            'region': country.get('region'),
            'subregion': country.get('subregion'),
            'emoji': country.get('emoji'),
            'states': state_summaries,
        }
        with open(os.path.join(country_dir, 'index.json'), 'w', encoding='utf-8') as f:
            json.dump(index_obj, f, ensure_ascii=False, separators=(',', ':'))

        written_countries += 1

    print(f'written countries: {written_countries}')
    print(f'total states written: {total_states}')
    print(f'total cities written: {total_cities}')

    # Remove the old flat {ISO2}.json files now that the folder versions
    # exist alongside them.
    removed = 0
    for fn in files:
        os.remove(fn)
        removed += 1
    print(f'removed old flat files: {removed}')

if __name__ == '__main__':
    main()
