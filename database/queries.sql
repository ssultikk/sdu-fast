-- SDU Fast — 12 SQL queries that answer real questions
-- Database: SQLite (the same tables as in database/schema.sql)
-- You can run every query in the app: Database tab -> SQL console (staff PIN needed).

-- 1. How big is the menu in each place, and what is the cheapest and the most expensive item?
SELECT r.name AS place,
       COUNT(DISTINCT m.item_id) AS items,
       MIN(v.price) AS cheapest,
       MAX(v.price) AS most_expensive
FROM Restaurants r
JOIN Categories c   ON c.restaurant_id = r.restaurant_id
JOIN MenuItems m    ON m.category_id = c.category_id
JOIN ItemVariants v ON v.item_id = m.item_id
WHERE m.is_available = 1
GROUP BY r.restaurant_id
ORDER BY items DESC;

-- 2. Which 10 dishes are sold the most?
SELECT r.name AS place, m.name AS item, SUM(oi.quantity) AS sold
FROM OrderItems oi
JOIN MenuItems m   ON m.item_id = oi.item_id
JOIN Categories c  ON c.category_id = m.category_id
JOIN Restaurants r ON r.restaurant_id = c.restaurant_id
JOIN Orders o      ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY m.item_id
ORDER BY sold DESC
LIMIT 10;

-- 3. How much money does each place earn?
SELECT r.name AS place,
       COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM Orders o
JOIN Restaurants r ON r.restaurant_id = o.restaurant_id
JOIN OrderItems oi ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
GROUP BY r.restaurant_id
ORDER BY revenue DESC;

-- 4. How many orders are in each status right now?
SELECT status, COUNT(*) AS orders
FROM Orders
GROUP BY status
ORDER BY orders DESC;

-- 5. Do students and teachers use pickup or delivery? What is the average order?
SELECT u.role, o.fulfillment, COUNT(*) AS orders, ROUND(AVG(o.total)) AS avg_total
FROM Orders o
JOIN Users u ON u.user_id = o.user_id
GROUP BY u.role, o.fulfillment;

-- 6. Which items cost 1000 tenge or less? (cheap lunch for students)
SELECT r.name AS place, m.name AS item, v.label AS size, v.price
FROM ItemVariants v
JOIN MenuItems m   ON m.item_id = v.item_id
JOIN Categories c  ON c.category_id = m.category_id
JOIN Restaurants r ON r.restaurant_id = c.restaurant_id
WHERE v.price <= 1000 AND m.is_available = 1
ORDER BY v.price ASC
LIMIT 15;

-- 7. Which items are already selling today? (every item starts the day with 30 portions)
SELECT r.name AS place, m.name AS item, m.stock
FROM MenuItems m
JOIN Categories c  ON c.category_id = m.category_id
JOIN Restaurants r ON r.restaurant_id = c.restaurant_id
WHERE m.stock < 30
ORDER BY m.stock ASC;

-- 8. KPI: how many minutes from "Received" to "Ready" (cycle time) for each order?
SELECT o.order_id,
       ROUND((julianday(ready.changed_at) - julianday(recv.changed_at)) * 24 * 60) AS minutes_to_ready
FROM Orders o
JOIN OrderStatusLog recv  ON recv.order_id = o.order_id  AND recv.status = 'Received'
JOIN OrderStatusLog ready ON ready.order_id = o.order_id AND ready.status IN ('Ready for Pickup', 'Out for Delivery')
ORDER BY o.order_id;

-- 9. Pickup log: who took the order with the QR code, and when?
SELECT o.order_id,
       u.first_name || ' ' || u.last_name AS customer,
       r.name AS place,
       o.pickup_token,
       o.picked_up_at
FROM Orders o
JOIN Users u       ON u.user_id = o.user_id
JOIN Restaurants r ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Picked Up'
ORDER BY o.picked_up_at DESC;

-- 10. How do people pay? (we store only the last 4 digits of a card)
SELECT method, COUNT(*) AS payments, SUM(amount) AS total_paid
FROM Payments
WHERE status = 'Paid'
GROUP BY method
ORDER BY total_paid DESC;

-- 11. How many rooms are in each building? (data loaded from the Excel file)
SELECT building, COUNT(*) AS rooms
FROM Rooms
WHERE is_active = 1
GROUP BY building
ORDER BY rooms DESC;

-- 12. Which rooms get the most deliveries?
SELECT o.room_label AS room, COUNT(*) AS deliveries, SUM(o.total) AS total
FROM Orders o
WHERE o.fulfillment = 'delivery'
GROUP BY o.room_id
ORDER BY deliveries DESC;

-- Bonus: the database itself blocks delivery for students (trigger trg_delivery_rules).
-- Running this gives the error DELIVERY_TEACHERS_ONLY, and nothing is saved.
-- INSERT INTO Orders (user_id, restaurant_id, fulfillment, room_id, status, subtotal, total, created_at, updated_at)
-- SELECT u.user_id, 1, 'delivery', NULL, 'Received', 0, 0, datetime('now'), datetime('now')
-- FROM Users u WHERE u.role = 'student' LIMIT 1;
