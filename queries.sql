-- Query 1
SELECT
  b.id AS booking_id,
  u.name AS attendee_name,
  e.id AS event_id,
  e.title AS event_title,
  b.tickets_booked AS tickets_booked,
  b.total_price AS total_price,
  b.status AS status
FROM
  bookings b
  INNER JOIN users u ON u.id = b.attendee_id
  INNER JOIN events e ON e.id = b.event_id
ORDER BY
  b.id ASC;


-- Query 2
SELECT
  e.id AS event_id,
  e.title AS title,
  e.category AS category
FROM
  events e
WHERE
  NOT EXISTS (
    SELECT
      1
    FROM
      bookings b
    WHERE
      b.event_id = e.id
  )
ORDER BY
  e.id ASC;


-- Query 3
SELECT
  e.id AS event_id,
  e.title AS title,
  e.available_seats AS available_seats,
  e.price AS price
FROM
  events e
WHERE
  e.category = 'tech'
  AND e.available_seats > 0
  AND e.date >= '2027-02-01 09:00:00+06'
ORDER BY
  e.date ASC,
  e.id ASC;


-- Query 4
SELECT
  e.id AS event_id,
  e.title AS title,
  COUNT(b.id) AS confirmed_bookings,
  SUM(b.tickets_booked) AS tickets_sold,
  SUM(b.total_price) AS revenue
FROM
  events e
  INNER JOIN bookings b ON b.event_id = e.id
WHERE
  b.status = 'confirmed'
GROUP BY
  e.id,
  e.title
HAVING
  COUNT(b.id) > 2
ORDER BY
  revenue DESC,
  e.id ASC;