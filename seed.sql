-- =====================================================================
-- Sample data taken from the app designs.
-- Run after schema.sql:  psql -d yakelner -f database/seed.sql
-- Image columns hold file names, matching assets/images/photos/ in the app.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Destinations
-- ---------------------------------------------------------------------
INSERT INTO destination_categories (name) VALUES
    ('Archaeological ruins'),
    ('Historical sites'),
    ('Bodies of water'),
    ('Tombs');

INSERT INTO destinations (slug, name, city, image, is_featured) VALUES
    ('abu-simbel',       'Abu Simbel',          'Abu Simbel', 'abu_simbel.jpg',          true),
    ('pyramids-of-giza', 'Pyramids of Giza',    'Giza',       'pyramids_giza.jpg',       false),
    ('nile-river',       'Nile River',          NULL,         'nile_river.jpg',          false),
    ('valley-of-kings',  'Valley of the Kings', 'Luxor',      'valley_of_the_kings.jpg', false),
    ('karnak-temple',    'Karnak Temple',       'Luxor',      'karnak_temple.jpg',       false);

INSERT INTO destination_category_links (destination_id, category_id)
SELECT d.id, c.id
FROM (VALUES
    ('abu-simbel',       'Historical sites'),
    ('pyramids-of-giza', 'Archaeological ruins'),
    ('pyramids-of-giza', 'Historical sites'),
    ('nile-river',       'Bodies of water'),
    ('valley-of-kings',  'Tombs'),
    ('valley-of-kings',  'Archaeological ruins'),
    ('karnak-temple',    'Historical sites')
) AS v (slug, category)
JOIN destinations d           ON d.slug = v.slug
JOIN destination_categories c ON c.name = v.category;

-- ---------------------------------------------------------------------
-- Hotels
-- ---------------------------------------------------------------------
INSERT INTO hotels (slug, name, summary, description, city, price_from, rating, image) VALUES
(
    'borg-el-arab-beach-resort',
    'Borg El Arab Beach Resort',
    'The place is beautiful and the beach is charming. The reception staff are more than wonderful, especially Mr. Mahmoud and Mr. Mustafa, who provide assistance at any time throughout the day.',
    $$اشعر وكأنك نجم واستمتع بالمعاملة والخدمات الراقية في Borg El Arab Beach Resort

Borg El Arab Beach Resort has a garden, terrace, a restaurant and bar in Dawwār ‘Abd al Qādir Qāsim. This 5-star hotel offers room service. The hotel features both free WiFi and free private parking.

Guests at the hotel can enjoy a buffet breakfast.

Speaking Arabic, German, English and French at the reception, staff are always on hand to help.

Borg el Arab International Airport is 34 km from the property.

أحب الأزواج تحديداً الموقع، وقيّموه 9.4 لرحلة لشخصين.
تم حساب المسافات في وصف مكان الإقامة باستخدام © OpenStreetMap$$,
    'Alexandria',
    1200, 4.8, 'borg_el_arab.jpg'
),
(
    'marmarica-boutique-cabanas',
    'Marmarica Boutique Cabanas - Ras El Hekma - North Coast',
    'Feel like a star and enjoy high-end treatment and services',
    'Feel like a star and enjoy high-end treatment and services',
    'North Coast',
    4999, 9.9, 'marmarica.jpg'
),
(
    'adriatica-hotel',
    'Adriatica Hotel',
    'Offering a restaurant, Adriatica Hotel Marsa Matrouh is located in Marsa Matrouh. Free WiFi is available in public areas. Each room will provide you with satellite TV and a balcony overlooking the sea and the city',
    'Offering a restaurant, Adriatica Hotel Marsa Matrouh is located in Marsa Matrouh. Free WiFi is available in public areas. Each room will provide you with satellite TV and a balcony overlooking the sea and the city',
    'Marsa Matrouh',
    3003, 9.8, 'adriatica.jpg'
);

INSERT INTO hotel_images (hotel_id, image, position)
SELECT h.id, v.image, v.position
FROM (VALUES
    ('borg-el-arab-beach-resort', 'borg_el_arab.jpg',         0),
    ('borg-el-arab-beach-resort', 'borg_el_arab_room.jpg',    1),
    ('borg-el-arab-beach-resort', 'borg_el_arab_balcony.jpg', 2)
) AS v (slug, image, position)
JOIN hotels h ON h.slug = v.slug;

-- ---------------------------------------------------------------------
-- Restaurants
-- ---------------------------------------------------------------------
INSERT INTO food_categories (name) VALUES
    ('Fruity Cakes'),
    ('Rolls'),
    ('Donuts'),
    ('Desserts');

INSERT INTO restaurants (slug, name, cuisine, image) VALUES
    ('saigon-restaurant-lounge', 'Saigon Restaurant & Lounge', 'Asian, modern', 'saigon.jpg'),
    ('al-ahram-restaurant',      'Al-Ahram Restaurant',        NULL,            'al_ahram_restaurant.jpg');

INSERT INTO restaurant_food_categories (restaurant_id, food_category_id)
SELECT r.id, f.id
FROM (VALUES
    ('saigon-restaurant-lounge', 'Fruity Cakes'),
    ('saigon-restaurant-lounge', 'Rolls'),
    ('saigon-restaurant-lounge', 'Donuts'),
    ('saigon-restaurant-lounge', 'Desserts')
) AS v (slug, category)
JOIN restaurants r     ON r.slug = v.slug
JOIN food_categories f ON f.name = v.category;

INSERT INTO dishes (name, rating, image) VALUES
    ('Popular Egyptian', 4, 'popular_egyptian.jpg');

-- ---------------------------------------------------------------------
-- Guides
-- ---------------------------------------------------------------------
INSERT INTO guides (full_name, rating, photo) VALUES
    ('Badr Al-Din', 5, 'guide_badr.jpg'),
    ('Nour Al-Din', 5, 'guide_nour.jpg');

COMMIT;
