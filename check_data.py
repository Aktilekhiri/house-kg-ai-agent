import pandas as pd

for name in ["users", "listings", "listing_observations", "photo_index"]:
    df = pd.read_parquet(f"data/raw/{name}.parquet")
    print(name, "- строк:", len(df))

df = pd.read_parquet("data/raw/listings.parquet")

locations = df[["region", "city", "address"]].drop_duplicates()
print("locations - строк:", len(locations))

features = 0
for col in ["security", "misc", "utilities", "legal_documents"]:
    features += df[col].dropna().str.split(",").str.len().sum()
print("listing_features - строк:", int(features))