-- =====================================================================
-- Yakelner database schema (PostgreSQL 13+, also works on Supabase)
-- Run:  psql -d yakelner -f database/schema.sql
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------
CREATE TYPE booking_type   AS ENUM ('hotel', 'restaurant', 'guide');
CREATE TYPE booking_status AS ENUM ('pending', 'confirmed', 'cancelled', 'completed');
CREATE TYPE favorite_type  AS ENUM ('destination', 'hotel', 'restaurant', 'dish', 'guide');
CREATE TYPE sender_type    AS ENUM ('user', 'guide');

-- ---------------------------------------------------------------------
-- Users & authentication  (Login / Create account / Forgot password)
-- ---------------------------------------------------------------------
CREATE TABLE users (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email         text        NOT NULL,
    full_name     text        NOT NULL,
    username      text        NOT NULL,
    -- Store a bcrypt/argon2 hash made by your backend. NEVER store the plain password.
    password_hash text        NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT users_email_format CHECK (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    CONSTRAINT users_username_len CHECK (char_length(username) >= 3)
);
CREATE UNIQUE INDEX users_email_key    ON users (lower(email));
CREATE UNIQUE INDEX users_username_key ON users (lower(username));

-- "Remember Me": long-lived refresh tokens
CREATE TABLE user_sessions (
    id                 bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id            bigint      NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    refresh_token_hash text        NOT NULL UNIQUE,
    remember_me        boolean     NOT NULL DEFAULT false,
    expires_at         timestamptz NOT NULL,
    created_at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX user_sessions_user_idx ON user_sessions (user_id);

-- "Forgot Password": one-time reset links sent by email
CREATE TABLE password_reset_tokens (
    id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id    bigint      NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token_hash text        NOT NULL UNIQUE,
    expires_at timestamptz NOT NULL,
    used_at    timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX password_reset_user_idx ON password_reset_tokens (user_id);

-- ---------------------------------------------------------------------
-- Destinations  (Explore Egypt)
-- ---------------------------------------------------------------------
CREATE TABLE destination_categories (
    id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE destinations (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    slug        text        NOT NULL UNIQUE,
    name        text        NOT NULL,
    description text,
    city        text,
    latitude    numeric(9, 6),
    longitude   numeric(9, 6),
    image       text,                       -- file name / storage path of the main photo
    is_featured boolean     NOT NULL DEFAULT false,  -- shown in the hero carousel
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE destination_category_links (
    destination_id bigint NOT NULL REFERENCES destinations (id) ON DELETE CASCADE,
    category_id    bigint NOT NULL REFERENCES destination_categories (id) ON DELETE CASCADE,
    PRIMARY KEY (destination_id, category_id)
);

CREATE TABLE destination_images (
    id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id bigint NOT NULL REFERENCES destinations (id) ON DELETE CASCADE,
    image          text   NOT NULL,
    position       int    NOT NULL DEFAULT 0
);
CREATE INDEX destination_images_dest_idx ON destination_images (destination_id, position);

-- ---------------------------------------------------------------------
-- Hotels  (Hotels list + Hotel details)
-- ---------------------------------------------------------------------
CREATE TABLE hotels (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    slug        text          NOT NULL UNIQUE,
    name        text          NOT NULL,
    summary     text,                         -- short text on the list card
    description text,                         -- full text on the details screen
    city        text,
    price_from  numeric(10, 2) NOT NULL CHECK (price_from >= 0),
    currency    char(3)       NOT NULL DEFAULT 'EGP',
    -- Score on a 0-10 scale. The app shows stars = score / 2 when the score is above 5.
    rating      numeric(3, 1) CHECK (rating BETWEEN 0 AND 10),
    image       text,
    is_active   boolean       NOT NULL DEFAULT true,
    created_at  timestamptz   NOT NULL DEFAULT now()
);
CREATE INDEX hotels_price_idx ON hotels (price_from);

CREATE TABLE hotel_images (
    id       bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id bigint NOT NULL REFERENCES hotels (id) ON DELETE CASCADE,
    image    text   NOT NULL,
    position int    NOT NULL DEFAULT 0
);
CREATE INDEX hotel_images_hotel_idx ON hotel_images (hotel_id, position);

-- ---------------------------------------------------------------------
-- Restaurants  (Restaurants screen: search, food chips, Menu / Book)
-- ---------------------------------------------------------------------
CREATE TABLE food_categories (
    id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE restaurants (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    slug        text        NOT NULL UNIQUE,
    name        text        NOT NULL,
    cuisine     text,                       -- e.g. "Asian, modern"
    description text,
    city        text,
    image       text,
    is_active   boolean     NOT NULL DEFAULT true,
    created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE restaurant_food_categories (
    restaurant_id    bigint NOT NULL REFERENCES restaurants (id) ON DELETE CASCADE,
    food_category_id bigint NOT NULL REFERENCES food_categories (id) ON DELETE CASCADE,
    PRIMARY KEY (restaurant_id, food_category_id)
);

CREATE TABLE menu_items (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    restaurant_id bigint         NOT NULL REFERENCES restaurants (id) ON DELETE CASCADE,
    name          text           NOT NULL,
    description   text,
    price         numeric(10, 2) CHECK (price >= 0),
    image         text
);
CREATE INDEX menu_items_restaurant_idx ON menu_items (restaurant_id);

-- Popular dishes (appear in My Favorite, e.g. "Popular Egyptian")
CREATE TABLE dishes (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          text          NOT NULL,
    rating        numeric(2, 1) CHECK (rating BETWEEN 0 AND 5),
    image         text,
    restaurant_id bigint REFERENCES restaurants (id) ON DELETE SET NULL
);

-- ---------------------------------------------------------------------
-- Tour guides  (Messages list + My Favorite + "Thank you" booking)
-- ---------------------------------------------------------------------
CREATE TABLE guides (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name     text          NOT NULL,
    bio           text,
    languages     text[]        NOT NULL DEFAULT '{}',
    rating        numeric(2, 1) CHECK (rating BETWEEN 0 AND 5),
    price_per_day numeric(10, 2) CHECK (price_per_day >= 0),
    photo         text,
    is_active     boolean       NOT NULL DEFAULT true,
    created_at    timestamptz   NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- Favorites  (heart button / My Favorite)
-- item_id points at the table named by item_type. Polymorphic on purpose,
-- so there is no foreign key; delete favorites when you delete an item.
-- ---------------------------------------------------------------------
CREATE TABLE favorites (
    id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id    bigint        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    item_type  favorite_type NOT NULL,
    item_id    bigint        NOT NULL,
    created_at timestamptz   NOT NULL DEFAULT now(),
    UNIQUE (user_id, item_type, item_id)
);
CREATE INDEX favorites_user_idx ON favorites (user_id, created_at DESC);

-- ---------------------------------------------------------------------
-- Bookings  (Check availability / Book now / Book table / Book guide)
-- Exactly one target column is set, matching "type".
-- ---------------------------------------------------------------------
CREATE TABLE bookings (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id       bigint         NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    type          booking_type   NOT NULL,
    hotel_id      bigint REFERENCES hotels (id),
    restaurant_id bigint REFERENCES restaurants (id),
    guide_id      bigint REFERENCES guides (id),
    starts_at     timestamptz    NOT NULL,   -- check-in / table time / tour start
    ends_at       timestamptz,               -- check-out / tour end
    party_size    int            NOT NULL DEFAULT 1 CHECK (party_size > 0),
    notes         text,
    status        booking_status NOT NULL DEFAULT 'pending',
    created_at    timestamptz    NOT NULL DEFAULT now(),
    CONSTRAINT bookings_dates CHECK (ends_at IS NULL OR ends_at >= starts_at),
    CONSTRAINT bookings_one_target CHECK (
        (type = 'hotel'      AND hotel_id IS NOT NULL AND restaurant_id IS NULL AND guide_id IS NULL) OR
        (type = 'restaurant' AND restaurant_id IS NOT NULL AND hotel_id IS NULL AND guide_id IS NULL) OR
        (type = 'guide'      AND guide_id IS NOT NULL AND hotel_id IS NULL AND restaurant_id IS NULL)
    )
);
CREATE INDEX bookings_user_idx  ON bookings (user_id, created_at DESC);
CREATE INDEX bookings_hotel_idx ON bookings (hotel_id, starts_at) WHERE hotel_id IS NOT NULL;

-- ---------------------------------------------------------------------
-- Messages  (Messages screen: one conversation per user + guide)
-- ---------------------------------------------------------------------
CREATE TABLE conversations (
    id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id    bigint      NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    guide_id   bigint      NOT NULL REFERENCES guides (id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, guide_id)
);

CREATE TABLE messages (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    conversation_id bigint      NOT NULL REFERENCES conversations (id) ON DELETE CASCADE,
    sender          sender_type NOT NULL,
    body            text        NOT NULL CHECK (char_length(body) > 0),
    sent_at         timestamptz NOT NULL DEFAULT now(),
    read_at         timestamptz
);
CREATE INDEX messages_conversation_idx ON messages (conversation_id, sent_at);

-- Feeds the Messages list: each guide with the latest message.
CREATE VIEW conversation_list AS
SELECT c.id            AS conversation_id,
       c.user_id,
       g.id            AS guide_id,
       g.full_name     AS guide_name,
       g.photo         AS guide_photo,
       m.body          AS last_message,
       m.sent_at       AS last_message_at
FROM conversations c
JOIN guides g ON g.id = c.guide_id
LEFT JOIN LATERAL (
    SELECT body, sent_at
    FROM messages
    WHERE conversation_id = c.id
    ORDER BY sent_at DESC
    LIMIT 1
) m ON true;

COMMIT;
