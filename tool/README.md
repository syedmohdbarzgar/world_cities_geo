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

# ۳) اسکریپت را اجرا کنید (خروجی مستقیماً به‌صورت پارتیشن‌بندی‌شده در ./out/data می‌رود):
python3 build_data.py

# خروجی از قبل به شکل نهایی است - فقط آن را جایگزین assets/data کنید:
rm -rf ../assets/data
cp -r out/data ../assets/data

# ۴) اعتبارسنجی ساختار در برابر مدل‌های Dart:
cd .. && python3 tool/validate_data.py

# ۵) (اختیاری، برای اپ‌های Flutter که می‌خواهند حجم APK را کم نگه دارند)
#    ساخت assets/data.zip از assets/data - جزئیات در README اصلی، بخش
#    «استفاده در Flutter - روش ۲»:
python3 tool/pack_data_zip.py
```

## ساختار خروجی

`build_data.py` دیگر یک فایل تخت به ازای هر کشور تولید نمی‌کند (که خواندن هر استان را کند می‌کرد، چون کل کشور باید پارس می‌شد). به‌جای آن، از ابتدا داده را پارتیشن‌بندی‌شده می‌نویسد:

```
assets/data/
  index.json                       ← فهرست سبک همه کشورها
  countries/
    IR/
      index.json                   ← متادیتای کشور + خلاصه هر استان (بدون شهرها)
      states/
        3929.json                  ← فقط شهرهای همان یک استان
        ...
```

اگر می‌خواهید داده‌های تخت قدیمی (یک فایل به ازای هر کشور) را به همین ساختار تبدیل کنید بدون این‌که کل پایپ‌لاین بالا (دانلود منابع خام + تطبیق ارتفاع) را دوباره اجرا کنید، از `tool/resplit_by_state.py` استفاده کنید.

## کشورهای بدون داده‌ی شهر در منبع dr5hn

Anguilla, Antarctica, Bouvet Island, British Indian Ocean Territory, Christmas Island,
Cocos (Keeling) Islands, Cook Islands, Curaçao, Falkland Islands, Gibraltar,
Heard Island and McDonald Islands, Macau S.A.R., Montserrat, Niue, Norfolk Island,
Northern Mariana Islands, Pitcairn Island, Saint Helena, Sint Maarten (Dutch part),
South Georgia, Svalbard and Jan Mayen Islands, Tokelau, Turks and Caicos Islands,
United States Minor Outlying Islands, Vatican City State, Virgin Islands (British),
Western Sahara.
