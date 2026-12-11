# CampusEats - CS 543 Assignment 2

## Services, Contracts & Schema

This package contains the Assignment 2 design benchmark:

- `design.pdf` - capabilities, named service responsibilities, contract tables, the full `placeOrder` specification, validation against the five service properties, and four-member work allocation
- `services.drawio` - editable service-boundary and interaction diagram with each service owner
- `services.png` - exported service diagram
- `schema.drawio` - editable entity-relationship diagram
- `schema.png` - exported ER diagram
- `schema.sql` - PostgreSQL `CREATE TABLE` sketch
- `brief.md` - CampusEats product brief used as the design input from Assignment 1

## Team allocation

| Member | Student ID | Assigned service(s) |
|---|---:|---|
| Dipesh Mishra | 20251651036 | Identity & Profile |
| Vivek Kumar | 20251651104 | Catalogue |
| Sandeep Parmar | 20251651081 | Ordering; `placeOrder` integration coordination |
| Suraj Kumar Saw | 20251651092 | Payment and Fulfilment |

Each member is responsible for the public contract and service-owned schema of the assigned service(s). Payment and Fulfilment remain separate services with separate data boundaries even though they are assigned to the same member. All members share the final boundary, integration, and consistency review.

## Design boundary

The design uses five services: Identity & Profile, Catalogue, Ordering, Payment, and Fulfilment. Each service owns its own data; cross-service identifiers are references exchanged through service contracts, not cross-service database foreign keys. `placeOrder` is the central checkout operation.

Open both `.drawio` files in [diagrams.net](https://app.diagrams.net) to review and edit the diagrams.
