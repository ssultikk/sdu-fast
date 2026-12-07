-- SDU Fast — database schema (SQLite)
-- Copied from index.html (const SCHEMA). The app runs this SQL when it creates a new database.
-- 12 tables, 2 triggers, 5 indexes.
--
-- Main links between tables:
--   Restaurants 1 - N Categories 1 - N MenuItems 1 - N ItemVariants (sizes and prices)
--   Users 1 - N Orders 1 - N OrderItems N - 1 MenuItems
--   Orders 1 - 1 Payments,  Orders 1 - N OrderStatusLog,  Rooms 1 - N Orders (delivery)
--   AppSettings keeps the QR signing key. Favorites links Users and Restaurants (N - N).

PRAGMA foreign_keys = ON;

CREATE TABLE Users (
  user_id       INTEGER PRIMARY KEY AUTOINCREMENT,
  university_id TEXT    NOT NULL UNIQUE,
  role          TEXT    NOT NULL CHECK (role IN ('student', 'teacher')),
  first_name    TEXT    NOT NULL,
  last_name     TEXT    NOT NULL,
  created_at    TEXT    NOT NULL,
  last_login_at TEXT
);

CREATE TABLE Restaurants (
  restaurant_id INTEGER PRIMARY KEY AUTOINCREMENT,
  slug          TEXT    NOT NULL UNIQUE,
  name          TEXT    NOT NULL,
  tagline       TEXT,
  pickup_point  TEXT,
  eta_text      TEXT,
  theme         TEXT,
  cover_emojis  TEXT,
  image_url     TEXT,
  sort_order    INTEGER NOT NULL DEFAULT 0,
  is_active     INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE Categories (
  category_id   INTEGER PRIMARY KEY AUTOINCREMENT,
  restaurant_id INTEGER NOT NULL REFERENCES Restaurants(restaurant_id),
  name          TEXT    NOT NULL,
  is_new        INTEGER NOT NULL DEFAULT 0,
  sort_order    INTEGER NOT NULL DEFAULT 0,
  UNIQUE (restaurant_id, name)
);

CREATE TABLE MenuItems (
  item_id        INTEGER PRIMARY KEY AUTOINCREMENT,
  category_id    INTEGER NOT NULL REFERENCES Categories(category_id),
  name           TEXT    NOT NULL,
  original_name  TEXT,
  name_kk        TEXT,
  name_ru        TEXT,
  description    TEXT,
  description_kk TEXT,
  description_ru TEXT,
  size_note      TEXT,
  emoji          TEXT,
  image_url      TEXT,
  stock          INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
  prep_minutes   INTEGER NOT NULL DEFAULT 5,
  is_available   INTEGER NOT NULL DEFAULT 1 CHECK (is_available IN (0, 1)),
  sort_order     INTEGER NOT NULL DEFAULT 0,
  UNIQUE (category_id, name)
);

CREATE TABLE ItemVariants (
  variant_id INTEGER PRIMARY KEY AUTOINCREMENT,
  item_id    INTEGER NOT NULL REFERENCES MenuItems(item_id) ON DELETE CASCADE,
  label      TEXT    NOT NULL DEFAULT '',
  price      INTEGER NOT NULL CHECK (price >= 0),
  sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE Rooms (
  room_id   INTEGER PRIMARY KEY AUTOINCREMENT,
  building  TEXT    NOT NULL DEFAULT '',
  floor     TEXT,
  number    TEXT    NOT NULL,
  name      TEXT,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  UNIQUE (building, number)
);

CREATE TABLE Orders (
  order_id      INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id       INTEGER NOT NULL REFERENCES Users(user_id),
  restaurant_id INTEGER NOT NULL REFERENCES Restaurants(restaurant_id),
  fulfillment   TEXT    NOT NULL CHECK (fulfillment IN ('pickup', 'delivery')),
  room_id       INTEGER REFERENCES Rooms(room_id),
  room_label    TEXT,                   -- copy of the room text at order time
  pickup_token  TEXT    UNIQUE,              -- short code the customer can say / type (e.g. 007-K4QXM)
  pickup_secret TEXT,                        -- random 128-bit secret inside the pickup QR code
  status        TEXT    NOT NULL DEFAULT 'Received'
                CHECK (status IN ('Received', 'Preparing', 'Ready for Pickup', 'Picked Up', 'Out for Delivery', 'Completed', 'Cancelled')),
  subtotal      INTEGER NOT NULL,
  delivery_fee  INTEGER NOT NULL DEFAULT 0,
  total         INTEGER NOT NULL,
  eta_minutes   INTEGER,
  created_at    TEXT    NOT NULL,
  updated_at    TEXT    NOT NULL,
  picked_up_at  TEXT                         -- time the QR / code was scanned at the counter
);

CREATE TABLE OrderItems (
  order_item_id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id      INTEGER NOT NULL REFERENCES Orders(order_id) ON DELETE CASCADE,
  item_id       INTEGER NOT NULL REFERENCES MenuItems(item_id),
  variant_label TEXT    NOT NULL DEFAULT '',
  quantity      INTEGER NOT NULL CHECK (quantity > 0),
  unit_price    INTEGER NOT NULL,
  kitchen_note  TEXT
);

CREATE TABLE Payments (
  payment_id      INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id        INTEGER NOT NULL UNIQUE REFERENCES Orders(order_id) ON DELETE CASCADE,
  method          TEXT    NOT NULL CHECK (method IN ('card', 'wallet')),
  amount          INTEGER NOT NULL,
  status          TEXT    NOT NULL CHECK (status IN ('Paid', 'Refunded')),
  card_last4      TEXT,
  provider        TEXT,                -- apple_pay / google_pay for wallet payments
  transaction_ref TEXT    NOT NULL,
  paid_at         TEXT    NOT NULL
);

CREATE TABLE OrderStatusLog (
  log_id     INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id   INTEGER NOT NULL REFERENCES Orders(order_id) ON DELETE CASCADE,
  status     TEXT    NOT NULL,
  changed_at TEXT    NOT NULL
);

-- Settings of this installation (the QR signing key lives here, never in the code)
CREATE TABLE AppSettings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE Favorites (
  user_id       INTEGER NOT NULL REFERENCES Users(user_id),
  restaurant_id INTEGER NOT NULL REFERENCES Restaurants(restaurant_id),
  PRIMARY KEY (user_id, restaurant_id)
);

-- Role rule inside the database: only teachers can order delivery, and delivery needs a room
CREATE TRIGGER trg_delivery_rules BEFORE INSERT ON Orders
WHEN NEW.fulfillment = 'delivery'
BEGIN
  SELECT RAISE(ABORT, 'DELIVERY_TEACHERS_ONLY')
  WHERE (SELECT role FROM Users WHERE user_id = NEW.user_id) <> 'teacher';
  SELECT RAISE(ABORT, 'DELIVERY_NEEDS_ROOM') WHERE NEW.room_id IS NULL;
END;

CREATE TRIGGER trg_delivery_rules_upd BEFORE UPDATE OF fulfillment, room_id, user_id ON Orders
WHEN NEW.fulfillment = 'delivery'
BEGIN
  SELECT RAISE(ABORT, 'DELIVERY_TEACHERS_ONLY')
  WHERE (SELECT role FROM Users WHERE user_id = NEW.user_id) <> 'teacher';
  SELECT RAISE(ABORT, 'DELIVERY_NEEDS_ROOM') WHERE NEW.room_id IS NULL;
END;

CREATE INDEX idx_items_category ON MenuItems(category_id);
CREATE INDEX idx_variants_item  ON ItemVariants(item_id);
CREATE INDEX idx_orders_user    ON Orders(user_id);
CREATE INDEX idx_orders_status  ON Orders(status);
CREATE INDEX idx_lines_order    ON OrderItems(order_id);
