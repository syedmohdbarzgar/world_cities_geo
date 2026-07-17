# Data Attribution / اتریبیوشن داده

The data in `assets/data/` is compiled from two open sources:

1. **Country / State / City hierarchy, names, coordinates, population, timezone**
   Source: [countries-states-cities-database](https://github.com/dr5hn/countries-states-cities-database) by Darshan Gada and contributors.
   License: **Open Database License (ODbL) v1.0**.
   - Attribution required: "Data by Countries States Cities Database, https://github.com/dr5hn/countries-states-cities-database, ODbL v1.0"
   - Share-alike: distributed derivatives of the database must remain under ODbL v1.0 (or a compatible license).

2. **Elevation**
   Source: [world-cities](https://github.com/joelacus/world-cities) by joelacus, which itself sources elevation from [Open-Meteo](https://open-meteo.com/) and place data from [GeoNames](https://www.geonames.org/).
   License: **Creative Commons Attribution 4.0 (CC BY 4.0)**.
   - Attribution required to GeoNames and the world-cities project.

3. **Qibla bearing** is computed by this package itself (great-circle bearing formula to 21.4225°N, 39.8262°E) — not sourced from either dataset above, no separate license applies.

If you redistribute this package or the compiled `assets/data/` files (including inside a compiled app), keep this NOTICE file or an equivalent attribution, and review the ODbL v1.0 full text before commercial/closed-source use: https://opendatacommons.org/licenses/odbl/1-0/
