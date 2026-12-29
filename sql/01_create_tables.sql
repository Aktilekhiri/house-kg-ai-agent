CREATE DATABASE IF NOT EXISTS house_kg CHARACTER SET utf8mb4;
USE house_kg;

CREATE TABLE users (
    user_id         VARCHAR(64) PRIMARY KEY,
    ads_count       INT,
    registered_date DATE
);

CREATE TABLE locations (
    location_id INT PRIMARY KEY,
    region      VARCHAR(50),
    city        VARCHAR(150),
    address     VARCHAR(255)
);

CREATE TABLE listings (
    listing_id    INT PRIMARY KEY,
    house_kg_id   VARCHAR(80) NOT NULL UNIQUE,
    user_id       VARCHAR(64),
    location_id   INT,
    deal          VARCHAR(20),
    property_type VARCHAR(40),
    seller_type   VARCHAR(40),
    company_slug  VARCHAR(150),
    complex_slug  VARCHAR(150),
    price_usd     DECIMAL(14,2),
    price_period  VARCHAR(20),
    area_m2       DECIMAL(12,2),
    rooms         INT,
    latitude      DECIMAL(9,6),
    longitude     DECIMAL(9,6),
    posted_date   DATE,
    FOREIGN KEY (user_id)     REFERENCES users(user_id),
    FOREIGN KEY (location_id) REFERENCES locations(location_id)
);

CREATE TABLE property_details (
    listing_id         INT PRIMARY KEY,
    building_series    VARCHAR(100),
    wall_material      VARCHAR(100),
    build_year         INT,
    floor_number       INT,
    floors_total       INT,
    heating            VARCHAR(150),
    property_condition VARCHAR(150),
    bathroom           VARCHAR(100),
    furniture          VARCHAR(100),
    FOREIGN KEY (listing_id) REFERENCES listings(listing_id)
);

CREATE TABLE listing_features (
    listing_id INT NOT NULL,
    category   VARCHAR(30) NOT NULL,
    feature    VARCHAR(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
    PRIMARY KEY (listing_id, category, feature),
    FOREIGN KEY (listing_id) REFERENCES listings(listing_id)
);

CREATE TABLE listing_stats (
    listing_id    INT NOT NULL,
    snapshot_date DATE NOT NULL,
    views         INT,
    favourites    INT,
    is_vip        BOOLEAN,
    is_premium    BOOLEAN,
    is_top        BOOLEAN,
    is_urgent     BOOLEAN,
    PRIMARY KEY (listing_id, snapshot_date),
    FOREIGN KEY (listing_id) REFERENCES listings(listing_id)
);

CREATE TABLE photos (
    photo_id   INT PRIMARY KEY,
    listing_id INT NOT NULL,
    url        VARCHAR(500),
    FOREIGN KEY (listing_id) REFERENCES listings(listing_id)
);