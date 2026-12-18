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
  b.id;