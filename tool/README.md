# بازتولید داده (Regenerating the data)

اسکریپت `build_data.py` همان اسکریپتی است که برای ساخت فایل‌های `assets/data/` استفاده شد. برای اجرای دوباره (مثلاً وقتی منابع بالادستی به‌روزرسانی شدند):

```bash
pip install numpy scipy --break-system-packages

# ۱) دیتاست کشور/استان/شهر (dr5hn) را دانلود کنید:
curl -sL -o countries.json https://raw.githubusercontent.com/dr5hn/countries-states-cities-database/master/json/countries.json
curl -sL -o states.json https://raw.githubusercontent.com/dr5hn/countries-states-cities-database/master/json/states.json
curl -sL -o json-cities.json.gz https://github.com/dr5hn/countries-states-cities-database/releases/latest/download/json-cities.json.gz
gunzip json-cities.json.gz

# ۲) دیتاست ارتفاع (joelacus) را دانلود کنید:
curl -sL -o cities_full.json "https://raw.githubusercontent.com/joelacus/world-cities/main/world_cities_(including_all_states_counties_elevations).json"

# ۳) اسکریپت را اجرا کنید (خروجی در ./out/data می‌رود):
python3 build_data.py

# ۴) خروجی را در assets/data کپی کنید:
cp out/data/_index.json ../assets/data/index.json
cp out/data/*.json ../assets/data/countries/
```

## کشورهای بدون داده‌ی شهر در منبع dr5hn

Anguilla, Antarctica, Bouvet Island, British Indian Ocean Territory, Christmas Island,
Cocos (Keeling) Islands, Cook Islands, Curaçao, Falkland Islands, Gibraltar,
Heard Island and McDonald Islands, Macau S.A.R., Montserrat, Niue, Norfolk Island,
Northern Mariana Islands, Pitcairn Island, Saint Helena, Sint Maarten (Dutch part),
South Georgia, Svalbard and Jan Mayen Islands, Tokelau, Turks and Caicos Islands,
United States Minor Outlying Islands, Vatican City State, Virgin Islands (British),
Western Sahara.
