import pandas as pd
from pathlib import Path

RAW = Path("data/raw")
CLEAN = Path("data/clean")
CLEAN.mkdir(parents=True, exist_ok=True)


def to_date(col):
    return pd.to_datetime(col, errors="coerce", utc=True, format="ISO8601").dt.strftime("%Y-%m-%d")


def text(col):
    return col.astype("string").str.strip().replace("", pd.NA)


def number(col, pattern):
    return pd.to_numeric(text(col).str.extract(pattern)[0], errors="coerce").astype("Int64")


def save(name, df):
    df.to_csv(CLEAN / f"{name}.csv", index=False, encoding="utf-8")
    print(f"{name:<18}{len(df):>9}", "OK" if len(df) >= 1000 else "TOO SMALL")


# Read the raw files
raw_users = pd.read_parquet(RAW / "users.parquet")
src = pd.read_parquet(RAW / "listings.parquet")
stats = pd.read_parquet(RAW / "listing_observations.parquet")
photos = pd.read_parquet(RAW / "photo_index.parquet")

# 1. users (names are not saved, for privacy)
users = raw_users.dropna(subset=["user_id"]).drop_duplicates("user_id")
users = users[["user_id", "ads_count", "registered_date"]].copy()
users["registered_date"] = to_date(users["registered_date"])
save("users", users)

# Every listing gets a simple number: 1, 2, 3 ...
src = src.dropna(subset=["house_kg_id"]).drop_duplicates("house_kg_id")
src = src.sort_values("house_kg_id").reset_index(drop=True)
src["listing_id"] = src.index + 1
ids = src[["listing_id", "house_kg_id"]]

# 2. locations: every unique address is saved once
place = ["region", "city", "address"]
for col in place:
    src[col] = text(src[col])
locations = src[place].dropna(how="all").drop_duplicates().reset_index(drop=True)
locations.insert(0, "location_id", locations.index + 1)
save("locations", locations)
src = src.merge(locations, on=place, how="left")

# 3. listings
known_user = src["author_user_id"].isin(users["user_id"])
listings = pd.DataFrame({
    "listing_id": src["listing_id"],
    "house_kg_id": src["house_kg_id"],
    "user_id": src["author_user_id"].where(known_user),
    "location_id": src["location_id"].astype("Int64"),
    "deal": src["deal"],
    "property_type": src["type"],
    "seller_type": src["seller_type"],
    "company_slug": src["company_slug"],
    "complex_slug": src["complex_slug"],
    "price_usd": src["price_usd"],
    "price_period": src["price_period"],
    "area_m2": src["area_m2"],
    "rooms": src["rooms_n"].astype("Int64"),
    "latitude": src["latitude"],
    "longitude": src["longitude"],
    "posted_date": to_date(src["posted_date"]),
})
save("listings", listings)

# 4. property_details: "1 этаж из 5" -> 1 and 5
material = text(src["building"]).str.split(",").str[0].str.strip()
material = material.mask(material.str.contains(r"\d{4}", na=False))
floors = number(src["floor"], r"из\s*(\d+)").fillna(number(src["floors_total"], r"(\d+)"))
details = pd.DataFrame({
    "listing_id": src["listing_id"],
    "building_series": text(src["building_series"]),
    "wall_material": material,
    "build_year": number(src["building"], r"(\d{4})"),
    "floor_number": number(src["floor"], r"^(-?\d+)"),
    "floors_total": floors,
    "heating": text(src["heating"]),
    "property_condition": text(src["condition"]),
    "bathroom": text(src["bathroom"]),
    "furniture": text(src["furniture"]),
})
save("property_details", details)

# 5. listing_features: "a, b, c" -> three rows
parts = []
for col in ["security", "misc", "utilities", "legal_documents"]:
    part = src[["listing_id"]].copy()
    part["category"] = col
    part["feature"] = text(src[col]).str.split(",")
    parts.append(part.explode("feature"))
features = pd.concat(parts, ignore_index=True)
features["feature"] = text(features["feature"]).str.lower()
save("listing_features", features.dropna().drop_duplicates())

# 6. listing_stats
stats = stats.merge(ids, on="house_kg_id")
stats["snapshot_date"] = to_date(stats["observed_at"])
stats = stats.sort_values("observed_at")
stats = stats.drop_duplicates(["listing_id", "snapshot_date"], keep="last")
flags = ["is_vip", "is_premium", "is_top", "is_urgent"]
stats[flags] = stats[flags].astype("boolean").astype("Int64")
stats[["views", "favourites"]] = stats[["views", "favourites"]].astype("Int64")
save("listing_stats", stats[["listing_id", "snapshot_date", "views", "favourites"] + flags])

# 7. photos (links only)
photos = photos[["foto_id", "house_kg_id", "url"]].merge(ids, on="house_kg_id")
photos = photos.drop_duplicates(["foto_id", "listing_id"]).reset_index(drop=True)
photos.insert(0, "photo_id", photos.index + 1)
save("photos", photos[["photo_id", "listing_id", "url"]])
