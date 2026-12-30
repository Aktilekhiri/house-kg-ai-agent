USE house_kg;

-- Base view: apartments on sale with a realistic price per m2.
-- 7 listings outside 300-5000 USD per m2 are removed as price errors.
CREATE OR REPLACE VIEW v_apartment_sales AS
SELECT l.listing_id, loc.city, l.seller_type, l.user_id, l.company_slug,
       l.price_usd, l.area_m2, l.rooms,
       l.price_usd / l.area_m2 AS price_m2
FROM listings l
JOIN locations loc ON loc.location_id = l.location_id
WHERE l.deal = 'sale'
  AND l.property_type = 'apartment'
  AND l.area_m2 >= 10
  AND l.price_usd / l.area_m2 BETWEEN 300 AND 5000;

-- Problem 1: price per m2 by city (at least 30 ads)
CREATE OR REPLACE VIEW v_city_prices AS
SELECT city,
       COUNT(*) AS ads,
       ROUND(AVG(price_m2)) AS avg_price_m2
FROM v_apartment_sales
GROUP BY city
HAVING COUNT(*) >= 30;

-- Problem 2a: price per m2 by condition
CREATE OR REPLACE VIEW v_condition_prices AS
SELECT d.property_condition,
       COUNT(*) AS ads,
       ROUND(AVG(a.price_m2)) AS avg_price_m2
FROM v_apartment_sales a
JOIN property_details d ON d.listing_id = a.listing_id
WHERE d.property_condition IS NOT NULL
GROUP BY d.property_condition;

-- Problem 2b: price per m2 by security feature
CREATE OR REPLACE VIEW v_security_prices AS
SELECT f.feature,
       COUNT(*) AS ads,
       ROUND(AVG(a.price_m2)) AS avg_price_m2
FROM v_apartment_sales a
JOIN listing_features f ON f.listing_id = a.listing_id
WHERE f.category = 'security'
GROUP BY f.feature
HAVING COUNT(*) >= 30;

-- Additional question: number of photos and views
CREATE OR REPLACE VIEW v_photos_views AS
SELECT CASE
         WHEN p.photo_count IS NULL THEN '00'
         WHEN p.photo_count <= 5    THEN '01-05'
         WHEN p.photo_count <= 10   THEN '06-10'
         WHEN p.photo_count <= 20   THEN '11-20'
         ELSE '21+'
       END AS photo_group,
       COUNT(*) AS ads,
       ROUND(AVG(s.views)) AS avg_views,
       ROUND(AVG(s.views / (DATEDIFF(s.snapshot_date, l.posted_date) + 1)), 1) AS avg_views_per_day
FROM listings l
JOIN listing_stats s ON s.listing_id = l.listing_id
LEFT JOIN (
    SELECT listing_id, COUNT(*) AS photo_count
    FROM photos
    GROUP BY listing_id
) p ON p.listing_id = l.listing_id
GROUP BY photo_group;

-- Problem 3: private owners and companies (apartments on sale)
CREATE OR REPLACE VIEW v_seller_comparison AS
SELECT a.seller_type,
       COUNT(*) AS ads,
       COUNT(DISTINCT COALESCE(a.user_id, a.company_slug)) AS sellers,
       ROUND(AVG(a.price_m2)) AS avg_price_m2,
       ROUND(AVG(COALESCE(p.photo_count, 0)), 1) AS avg_photos
FROM v_apartment_sales a
LEFT JOIN (
    SELECT listing_id, COUNT(*) AS photo_count
    FROM photos
    GROUP BY listing_id
) p ON p.listing_id = a.listing_id
GROUP BY a.seller_type;

-- Problem 4: apartments at least 20% cheaper per m2 than similar ones.
-- Similar = same city, number of rooms and condition (at least 30 ads).
CREATE OR REPLACE VIEW v_cheaper_than_similar AS
SELECT listing_id, city, address, rooms, property_condition,
       price_usd, area_m2,
       ROUND(price_m2) AS price_m2,
       ROUND(similar_avg) AS similar_avg_price_m2,
       ROUND(100 * (1 - price_m2 / similar_avg)) AS percent_cheaper
FROM (
    SELECT a.listing_id, a.city, loc.address, a.rooms, d.property_condition,
           a.price_usd, a.area_m2, a.price_m2,
           AVG(a.price_m2) OVER w AS similar_avg,
           COUNT(*) OVER w AS similar_ads
    FROM v_apartment_sales a
    JOIN property_details d ON d.listing_id = a.listing_id
    JOIN listings l         ON l.listing_id = a.listing_id
    JOIN locations loc      ON loc.location_id = l.location_id
    WHERE a.rooms IS NOT NULL
      AND d.property_condition IS NOT NULL
    WINDOW w AS (PARTITION BY a.city, a.rooms, d.property_condition)
) t
WHERE similar_ads >= 30
  AND price_m2 <= 0.8 * similar_avg;
