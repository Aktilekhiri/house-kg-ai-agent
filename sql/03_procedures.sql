USE house_kg;

DROP PROCEDURE IF EXISTS sp_city_report;
DROP PROCEDURE IF EXISTS sp_feature_effect;
DROP PROCEDURE IF EXISTS sp_find_apartments;

DELIMITER $$

-- Problem 1: apartment prices in one city, by number of rooms
CREATE PROCEDURE sp_city_report(IN p_city VARCHAR(150))
BEGIN
    SELECT rooms,
           COUNT(*) AS ads,
           ROUND(AVG(price_usd)) AS avg_price,
           ROUND(AVG(price_m2)) AS avg_price_m2
    FROM v_apartment_sales
    WHERE city = p_city AND rooms IS NOT NULL
    GROUP BY rooms
    ORDER BY rooms;
END $$

-- Problem 2: compare apartments with and without one feature
CREATE PROCEDURE sp_feature_effect(IN p_feature VARCHAR(150))
BEGIN
    SELECT IF(f.listing_id IS NULL, 'not mentioned', 'has feature') AS feature_status,
           COUNT(*) AS ads,
           ROUND(AVG(a.price_m2)) AS avg_price_m2
    FROM v_apartment_sales a
    LEFT JOIN (
        SELECT DISTINCT listing_id
        FROM listing_features
        WHERE feature = p_feature
    ) f ON f.listing_id = a.listing_id
    GROUP BY feature_status;
END $$

-- Search: the cheapest apartments per m2 for a buyer
CREATE PROCEDURE sp_find_apartments(
    IN p_city VARCHAR(150),
    IN p_rooms INT,
    IN p_max_price DECIMAL(14,2)
)
BEGIN
    SELECT a.listing_id, loc.address, a.price_usd, a.area_m2,
           ROUND(a.price_m2) AS price_m2
    FROM v_apartment_sales a
    JOIN listings l    ON l.listing_id = a.listing_id
    JOIN locations loc ON loc.location_id = l.location_id
    WHERE a.city = p_city
      AND a.rooms = p_rooms
      AND a.price_usd <= p_max_price
    ORDER BY a.price_m2
    LIMIT 10;
END $$

DELIMITER ;
