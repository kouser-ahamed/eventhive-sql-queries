# EventHive - Event Booking Database

## Project Overview
EventHive is a PostgreSQL database for a small event booking platform.
Organizers create events, users book tickets, and the database keeps track of seats, booking history and how much each event has earned.

An EventHive organizer mainly wants to know two things: which events have never been booked, and how much the popular events have made. To answer that correctly, the design has to handle two rules. One booking can cover several tickets, and a cancelled booking gives its seats back.

The project covers relational design (primary keys, foreign keys, constraints) and four SQL reports using joins, existence checks, filtering and grouping.

---

## Design Considerations
- The database has three tables: `users`, `events` and `bookings`.
- A user can be an `attendee` (default) or an `organizer`. Both can book tickets, but an organizer cannot book their own event.
- A user can book the same event more than once, so there is no unique rule on `(event_id, attendee_id)`.
- Roles and booking statuses are limited with CHECK constraints, so only the allowed values can be saved.
- `total_price` is saved at the time of booking. If the event price changes later, old bookings keep their original total.
- A cancelled booking is never deleted. It stays in the table as history, but it is not counted in sales or revenue.
- Money is stored as `NUMERIC(10,2)` so amounts always have two decimal places.
- Passwords are stored as hashes, never as plain text.
- Every table has `created_at` and `updated_at`, filled in automatically. `updated_at` is refreshed whenever a row changes.

---

## Database Tables

### Users Table
Stores everyone who has an account.

Attributes:
- id (Primary Key, auto-generated)
- name (required)
- email (Unique, required)
- password (required, hashed)
- role (attendee or organizer, default attendee)
- created_at, updated_at

---

### Events Table
Stores the events created by organizers.

Attributes:
- id (Primary Key, auto-generated)
- title (required, not unique because two events can share a title)
- description (required)
- category (required)
- date (date and time of the event)
- location (required)
- total_seats (greater than 0)
- available_seats (between 0 and total_seats, starts equal to total_seats)
- price (0 or more, two decimal places)
- organizer_id (Foreign Key referencing Users)
- created_at, updated_at

---

### Bookings Table
Stores every booking a user makes. It links users and events.

Attributes:
- id (Primary Key, auto-generated)
- event_id (Foreign Key referencing Events)
- attendee_id (Foreign Key referencing Users)
- tickets_booked (at least 1)
- total_price (0 or more, fixed at booking time)
- status (confirmed or cancelled, default confirmed)
- created_at, updated_at

---

## Booking Rules
- A confirmed booking reduces `available_seats` by the number of tickets booked.
- If there are not enough seats left, the booking is rejected.
- Cancelling a booking adds its seats back to `available_seats`.
- `total_price = tickets_booked x price` at the moment of booking.

For example, in the sample data event 104 changed its price from 300 to 350 after booking 7. Bookings 4 and 7 still show the old price (300 and 600), and the later bookings use 350.

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User → Events (organizes) | 1:N | N:1 | An organizer can run zero or more events. Each event has one organizer (`organizer_id`). |
| User → Bookings (makes) | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user (`attendee_id`). |
| Event → Bookings (receives) | 1:N | N:1 | An event can have zero or more bookings. Each booking is for one event (`event_id`). |
| Users ↔ Events (attends) | M:N | M:N | A user can attend many events and an event can have many attendees. The `bookings` table sits in the middle and stores the extra data: tickets, price and status. |

The organizer relationship is separate from attendance. `events.organizer_id` tells who runs the event, while `bookings.attendee_id` tells who is going.

---

## ERD
[EventHive ERD](https://tinyurl.com/ennz3u6h)

The ERD shows:
- all three tables with their fields and PostgreSQL data types
- primary keys (PK) and foreign keys (FK)
- constraints: NOT NULL, UNIQUE, DEFAULT and CHECK rules
- the three 1:N relationships, labelled at both ends using crow's foot notation
- the M:N attendance relationship through `bookings`
- a notes box with the business rules

---

## queries.sql Explanation

All four queries are written in `queries.sql`, in order, and each one is labelled with a comment (`-- Query 1` to `-- Query 4`).

---

### Query 1: INNER JOIN
Requirement:
Show every booking with the attendee's name and the event title. Cancelled bookings must be included. Order by booking ID.

Explanation:
`bookings` is joined to `users` through `attendee_id` and to `events` through `event_id`, both with INNER JOIN.
Because of the foreign keys, every booking always points to a real user and a real event, so no booking is dropped by the join.
There is no status filter, so confirmed and cancelled bookings both show up.
`total_price` comes straight from the booking, so it shows the original amount even if the event price changed later.

Result (first rows of 15):

| booking_id | attendee_name | event_id | event_title | tickets_booked | total_price | status |
|---:|---|---:|---|---:|---:|---|
| 1 | Nadia Islam | 101 | SQL Bootcamp | 2 | 1000.00 | confirmed |
| 2 | Arif Rahman | 102 | Acoustic Night | 4 | 3200.00 | confirmed |
| 3 | Sami Khan | 101 | SQL Bootcamp | 1 | 500.00 | confirmed |
| 4 | Nadia Islam | 104 | SQL Bootcamp | 1 | 300.00 | confirmed |
| 5 | Nadia Islam | 102 | Acoustic Night | 1 | 800.00 | cancelled |

---

### Query 2: NOT EXISTS
Requirement:
Find events that have never received a booking.

Explanation:
For each event, the inner SELECT looks for any row in `bookings` with the same `event_id`.
NOT EXISTS keeps the event only when that search finds nothing.
I did not filter by status inside the subquery on purpose. A cancelled booking is still booking history, so event 106 (which only has one cancelled booking) is correctly left out.

Result:

| event_id | title | category |
|---:|---|---|
| 103 | Git Workshop | tech |
| 105 | Design Lab | workshop |

---

### Query 3: WHERE
Requirement:
List `tech` events that still have at least one seat and start on or after 1 February 2027, 09:00 Dhaka time.

Explanation:
Three conditions are joined with AND: the category is `tech`, `available_seats` is above zero, and the date is on or after `2027-02-01 09:00:00+06`.
The cutoff is a fixed timestamp with the Dhaka offset, so the result does not depend on the day the query is run.
I used `>=`, so event 103, which starts exactly at 9:00 AM, is included.
Event 104 starts later but has no seats left, so it is filtered out. Event 106 is before the cutoff.
The result is sorted by start time, then by event ID.

Result:

| event_id | title | available_seats | price |
|---:|---|---:|---:|
| 103 | Git Workshop | 20 | 0.00 |
| 101 | SQL Bootcamp | 6 | 500.00 |

---

### Query 4: GROUP BY and HAVING
Requirement:
Show events with more than two confirmed bookings, with the number of confirmed bookings, total tickets sold and revenue.

Explanation:
WHERE removes cancelled bookings before the grouping happens, because WHERE filters rows.
GROUP BY event ID makes one group per event. This keeps events 101 and 104 separate even though both are called "SQL Bootcamp".
COUNT gives the number of confirmed bookings, and SUM adds up the tickets and the saved `total_price` values.
HAVING then removes groups with two or fewer confirmed bookings, because HAVING filters groups after COUNT and SUM are calculated. That is why event 102 is not listed: it sold 5 tickets but only across 2 confirmed bookings.
The result is sorted by revenue (highest first). Events 101 and 107 both earned 3000.00, so the smaller ID (101) comes first.

Result:

| event_id | title | confirmed_bookings | tickets_sold | revenue |
|---:|---|---:|---:|---:|
| 101 | SQL Bootcamp | 3 | 6 | 3000.00 |
| 107 | Photo Walk | 3 | 5 | 3000.00 |
| 104 | SQL Bootcamp | 4 | 6 | 1950.00 |

---

## Key Features
- Clean three-table design with proper primary keys, foreign keys and constraints
- M:N attendance handled through the `bookings` table
- Ticket price saved at booking time, so old totals never change
- Cancelled bookings kept as history but left out of sales and revenue
- Use of INNER JOIN, NOT EXISTS, WHERE, GROUP BY, HAVING, COUNT and SUM
- Queries tested in PostgreSQL against the sample dataset (5 users, 7 events, 15 bookings)

---

## Viva Video
[EventHive Viva Video](https://drive.google.com/file/d/1XytHOsj-WrHA1Ov_IlMhNw0V4HcgDb9t/view?usp=sharing)

---

## Conclusion
EventHive shows how an event booking platform can be modelled with three related tables.
The foreign keys keep every booking connected to a real user and a real event, and the constraints stop invalid data like negative prices or too many seats.
With joins, existence checks, filters and grouped reports, the organizer can see the full booking history, find events nobody has booked, spot upcoming events with free seats, and check how much each popular event has earned.
