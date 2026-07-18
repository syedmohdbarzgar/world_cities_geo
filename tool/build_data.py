import json, math, os
from collections import defaultdict
import numpy as np
from scipy.spatial import cKDTree

# ---------- Load sources ----------
with open('countries.json', encoding='utf-8') as f:
    countries_raw = json.load(f)
with open('states.json', encoding='utf-8') as f:
    states_raw = json.load(f)
with open('json-cities.json', encoding='utf-8') as f:
    cities_raw = json.load(f)
with open('cities_full.json', encoding='utf-8') as f:
    elev_raw = json.load(f)  # joelacus dataset: country, state, county, name, lat, lng, elevation

print('countries:', len(countries_raw), 'states:', len(states_raw), 'cities:', len(cities_raw), 'elev source:', len(elev_raw))

# ---------- Build elevation lookup (KDTree per country) ----------
elev_by_country = defaultdict(list)
for e in elev_raw:
    try:
        lat = float(e['lat']); lng = float(e['lng']); elev = float(e['elevation'])
    except (ValueError, TypeError):
        continue
    elev_by_country[e['country']].append((lat, lng, elev))

trees = {}
for cc, pts in elev_by_country.items():
    arr = np.array([(p[0], p[1]) for p in pts])
    trees[cc] = (cKDTree(arr), [p[2] for p in pts])

def haversine_km(lat1, lon1, lat2, lon2):
    R = 6371.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlambda = math.radians(lon2 - lon1)
    a = math.sin(dphi/2)**2 + math.cos(p1)*math.cos(p2)*math.sin(dlambda/2)**2
    return 2*R*math.asin(math.sqrt(a))

def find_elevation(cc, lat, lng, max_km=8.0):
    entry = trees.get(cc)
    if not entry:
        return None
    tree, elevs = entry
    dist, idx = tree.query([lat, lng], k=1)
    # dist is in degrees (approx) - do a real check with haversine using the matched point
    pt_lat, pt_lng = tree.data[idx]
    real_km = haversine_km(lat, lng, pt_lat, pt_lng)
    if real_km <= max_km:
        return elevs[idx]
    return None

# ---------- Qibla bearing calculation ----------
KAABA_LAT = 21.4225
KAABA_LNG = 39.8262

def qibla_bearing(lat, lng):
    phi1 = math.radians(lat)
    phi2 = math.radians(KAABA_LAT)
    dlambda = math.radians(KAABA_LNG - lng)
    x = math.sin(dlambda) * math.cos(phi2)
    y = math.cos(phi1)*math.sin(phi2) - math.sin(phi1)*math.cos(phi2)*math.cos(dlambda)
    theta = math.atan2(x, y)
    bearing = (math.degrees(theta) + 360) % 360
    return round(bearing, 2)

# sanity check against user's Tabriz example: lat 38.0962, lng 46.2738 -> expected ~48.5
tabriz_q = qibla_bearing(38.0962, 46.2738)
print('Tabriz qibla check (expect ~48.5):', tabriz_q)

# ---------- Build country metadata ----------
countries_by_iso2 = {c['iso2']: c for c in countries_raw if c.get('iso2')}

# ---------- Build state metadata keyed by state id ----------
states_by_id = {s['id']: s for s in states_raw}

# ---------- Group cities by country -> state ----------
data_by_country = defaultdict(lambda: defaultdict(list))
matched = 0
unmatched = 0
for c in cities_raw:
    cc = c.get('country_code')
    if not cc:
        continue
    try:
        lat = float(c['latitude']); lng = float(c['longitude'])
    except (TypeError, ValueError):
        continue
    elev = find_elevation(cc, lat, lng)
    if elev is not None:
        matched += 1
    else:
        unmatched += 1
    qibla = qibla_bearing(lat, lng)
    fa_name = None
    tr = c.get('translations') or {}
    if tr.get('fa'):
        fa_name = tr['fa']
    elif c.get('native'):
        fa_name = c['native']

    city_entry = {
        'id': c['id'],
        'name': c['name'],
        'native_name': fa_name,
        'location': {'lat': round(lat, 5), 'lng': round(lng, 5)},
        'qibla_rotation': qibla,
        'elevation': round(elev) if elev is not None else None,
        'population': c.get('population'),
        'timezone': c.get('timezone'),
    }
    state_id = c.get('state_id')
    data_by_country[cc][state_id].append(city_entry)

print('elevation matched:', matched, 'unmatched:', unmatched)

# ---------- Assemble final per-country / per-state structures ----------
# Data is shipped pre-partitioned: one small index.json per country (meta
# + per-state summary, no cities) plus one small file per state under
# states/{key}.json (that state's cities only). This lets the Dart
# repository load a single province without ever parsing a whole
# country's worth of cities. See lib/src/repository.dart.
OUT_ROOT = 'out/data'
os.makedirs(OUT_ROOT, exist_ok=True)

def state_key(state_id):
    return str(state_id) if state_id is not None else '_none'

def bbox_of(cities):
    lats = [c['location']['lat'] for c in cities]
    lngs = [c['location']['lng'] for c in cities]
    return {
        'min_lat': round(min(lats), 5),
        'max_lat': round(max(lats), 5),
        'min_lng': round(min(lngs), 5),
        'max_lng': round(max(lngs), 5),
    }

country_index = []
total_cities_out = 0
total_states_out = 0

for cc, states_dict in data_by_country.items():
    country_meta = countries_by_iso2.get(cc)
    if not country_meta:
        continue

    country_dir = os.path.join(OUT_ROOT, 'countries', cc)
    states_dir = os.path.join(country_dir, 'states')
    os.makedirs(states_dir, exist_ok=True)

    state_summaries = []
    for state_id, cities in states_dict.items():
        state_meta = states_by_id.get(state_id) if state_id else None
        cities_sorted = sorted(cities, key=lambda x: x['name'])
        name = state_meta['name'] if state_meta else None
        native_name = (state_meta.get('native') if state_meta else None) or None
        key = state_key(state_id)

        with open(os.path.join(states_dir, f'{key}.json'), 'w', encoding='utf-8') as f:
            json.dump({
                'id': state_id,
                'name': name,
                'native_name': native_name,
                'cities': cities_sorted,
            }, f, ensure_ascii=False, separators=(',', ':'))

        summary = {
            'key': key,
            'id': state_id,
            'name': name,
            'native_name': native_name,
            'cities_count': len(cities_sorted),
        }
        if cities_sorted:
            summary['bbox'] = bbox_of(cities_sorted)
        state_summaries.append(summary)

        total_states_out += 1
        total_cities_out += len(cities_sorted)

    state_summaries.sort(key=lambda s: (s['name'] is None, s['name'] or ''))

    country_index_obj = {
        'id': country_meta['id'],
        'iso2': country_meta['iso2'],
        'iso3': country_meta['iso3'],
        'name': country_meta['name'],
        'native_name': country_meta.get('native'),
        'name_fa': (country_meta.get('translations') or {}).get('fa'),
        'capital': country_meta.get('capital'),
        'region': country_meta.get('region'),
        'subregion': country_meta.get('subregion'),
        'emoji': country_meta.get('emoji'),
        'states': state_summaries,
    }
    with open(os.path.join(country_dir, 'index.json'), 'w', encoding='utf-8') as f:
        json.dump(country_index_obj, f, ensure_ascii=False, separators=(',', ':'))

    country_index.append({
        'iso2': country_meta['iso2'],
        'iso3': country_meta['iso3'],
        'name': country_meta['name'],
        'native_name': country_meta.get('native'),
        'name_fa': (country_meta.get('translations') or {}).get('fa'),
        'region': country_meta.get('region'),
        'emoji': country_meta.get('emoji'),
        'states_count': len(state_summaries),
        'cities_count': sum(s['cities_count'] for s in state_summaries),
    })

country_index.sort(key=lambda x: x['iso2'])
with open(os.path.join(OUT_ROOT, 'index.json'), 'w', encoding='utf-8') as f:
    json.dump(country_index, f, ensure_ascii=False, separators=(',', ':'))

print('countries written:', len(country_index))
print('total states:', total_states_out)
print('total cities:', total_cities_out)

# total size
total_size = 0
for root, _dirs, files in os.walk(OUT_ROOT):
    for fn in files:
        total_size += os.path.getsize(os.path.join(root, fn))
print('total data size (MB):', round(total_size/1024/1024, 2))
