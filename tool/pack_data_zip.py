"""
Packs assets/data/ into a single assets/data.zip.

This is for Flutter apps that want to keep their APK/IPA small: bundle
just this one compressed file instead of ~4,500 loose JSON files, then
extract it to local storage once on first launch using
BundledDataExtractor (see lib/src/bundled_data_extractor.dart) and read
from there via FileSystemDataLoader from then on.

The loose assets/data/ folder is still shipped too, for plain-Dart/CLI/
desktop use where there's no APK size to worry about and no extraction
step needed.

Usage: python3 tool/pack_data_zip.py
"""
import os
import zipfile

DATA_DIR = 'assets/data'
OUT_ZIP = 'assets/data.zip'


def main():
    if os.path.exists(OUT_ZIP):
        os.remove(OUT_ZIP)

    file_count = 0
    with zipfile.ZipFile(OUT_ZIP, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for root, _dirs, files in os.walk(DATA_DIR):
            for fn in sorted(files):
                full_path = os.path.join(root, fn)
                # Store paths relative to DATA_DIR, so extracting lands
                # files at <targetDir>/index.json, <targetDir>/countries/..,
                # matching exactly what FileSystemDataLoader expects.
                arcname = os.path.relpath(full_path, DATA_DIR)
                zf.write(full_path, arcname)
                file_count += 1

    raw_size = sum(
        os.path.getsize(os.path.join(root, fn))
        for root, _dirs, files in os.walk(DATA_DIR)
        for fn in files
    )
    zip_size = os.path.getsize(OUT_ZIP)
    print(f'packed {file_count} files')
    print(f'raw size:  {raw_size/1024/1024:.2f} MB')
    print(f'zip size:  {zip_size/1024/1024:.2f} MB')
    print(f'ratio:     {100 * zip_size / raw_size:.1f}% of original')


if __name__ == '__main__':
    main()
