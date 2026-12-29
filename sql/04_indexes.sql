USE house_kg;

-- Index 1: search by feature (used in sp_feature_effect)
CREATE INDEX idx_features_feature ON listing_features (feature, listing_id);

-- Index 2: search by city
CREATE INDEX idx_locations_city ON locations (city);

-- Index 3: search by deal, property type and price
CREATE INDEX idx_listings_search ON listings (deal, property_type, price_usd);