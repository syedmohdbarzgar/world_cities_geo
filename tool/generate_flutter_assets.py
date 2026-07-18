"""
Generates the exact `assets:` entries a Flutter app's pubspec.yaml needs
to bundle this package's data.

IMPORTANT: Flutter does NOT include subfolders automatically. Declaring
`assets/data/` in pubspec.yaml only bundles files directly inside that
folder (just index.json) - NOT the countries/ subfolder, and not each
country's states/ subfolder either. Every folder that directly contains
files you want bundled must be listed. See:
https://docs.flutter.dev/ui/assets/assets-and-images

Usage:
    # Only the countries you actually need (recommended - keeps app size
    # down, since bundling all 223 countries is rarely necessary):
    python3 tool/generate_flutter_assets.py IR US GB

    # Every country (moderately large: full dataset, all 223):
    python3 tool/generate_flutter_assets.py --all

Prints YAML you can paste under `flutter: assets:` in pubspec.yaml.
"""
import argparse
import os

DATA_DIR = 'assets/data'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('iso2', nargs='*', help='ISO2 codes to include (e.g. IR US GB)')
    parser.add_argument('--all', action='store_true', help='include every bundled country')
    args = parser.parse_args()

    countries_root = os.path.join(DATA_DIR, 'countries')
    available = sorted(
        d for d in os.listdir(countries_root)
        if os.path.isdir(os.path.join(countries_root, d))
    )

    if args.all:
        selected = available
    elif args.iso2:
        selected = [c.upper() for c in args.iso2]
        missing = [c for c in selected if c not in available]
        if missing:
            raise SystemExit(f'Unknown ISO2 code(s), not found under {countries_root}: {missing}')
    else:
        raise SystemExit('Pass one or more ISO2 codes, or --all. See --help.')

    lines = ['    - assets/data/index.json']
    for cc in selected:
        lines.append(f'    - assets/data/countries/{cc}/index.json')
        lines.append(f'    - assets/data/countries/{cc}/states/')

    print('# Paste under flutter: -> assets: in pubspec.yaml')
    print('# Note: a directory entry (trailing "/") bundles every file directly')
    print('# inside it - that\'s enough for states/, since state json files sit')
    print('# flat inside it with no further nesting.')
    print('\n'.join(lines))
    print(f'\n# ({len(selected)} countries, {len(lines)} lines)')


if __name__ == '__main__':
    main()
