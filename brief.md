# CampusEats - Project Brief

## What the system does

CampusEats is a campus food-ordering service that helps students find food available from participating campus canteens and food vendors. A student can browse vendors, search menu items, view prices and availability, add items to a temporary cart, and place an order for pickup or campus delivery. The system records the order, coordinates payment, and shows progress while the vendor accepts and prepares the food. Vendor staff use a separate portal to maintain their vendor's menu and availability and to update the fulfilment status. An administrator can manage access and oversee the service.

The first design version keeps each order with one vendor. A cart is temporary client-side state until checkout. At checkout the server rechecks prices and availability, reserves the requested items, coordinates payment and fulfilment, and then returns an order reference and status. A payment method is represented by a secure provider token/reference; CampusEats does not store raw payment-card information.

## Who uses the system

- **Student / customer:** discovers food, manages a cart, submits an order, pays, tracks progress, and cancels an eligible order.
- **Vendor owner or staff:** manages the vendor profile and menu, changes item availability, accepts orders, and updates preparation or pickup/delivery progress.
- **Administrator:** manages access and supports normal system operation.
- **External payment provider:** authorises, captures, voids, or refunds a payment through the Payment Service. It is an external system, not a human CampusEats role.

## Nouns (things, people, and services)

**People and roles:** student, customer, vendor owner, vendor staff, administrator.

**Business objects:** vendor, menu, menu item, category, price, availability, cart, cart item, order, order item, order status, campus address, payment method reference, payment, fulfilment, pickup code, delivery details, reservation, reservation item, status event.

**System services:** Identity & Profile Service, Catalogue Service, Ordering Service, Payment Service, Fulfilment Service, Student App, Vendor Portal, external payment provider.

## Verbs (actions, jobs, and contracts)

- Register an account; authenticate a user; update a profile; manage saved campus addresses.
- Browse vendors; search vendors and menu items; filter by category or availability; view a menu and item details.
- Add an item to a cart; change a quantity; remove an item; review a cart.
- Quote items; validate current prices; check availability; reserve items; commit a reservation; release a reservation.
- Place an order; retrieve an order; list a customer's orders; cancel an eligible order.
- Authorise a payment; capture a payment; void an authorisation; refund a payment; check payment status.
- Create fulfilment work; accept an order; prepare an order; mark it ready; record pickup or delivery; check fulfilment status.
- Create or update a vendor menu item; change item availability; manage vendor information.

## Scope boundaries

Identity owns user and address information. Catalogue owns vendors, menu items, prices, availability, and item reservations. Ordering owns submitted orders, order-item snapshots, and order history. Payment owns payment attempts and payment events. Fulfilment owns vendor work and fulfilment progress. Each service is the sole writer of its data; other services call its contract instead of reading its database. These boundaries are the baseline for `services.drawio`, `schema.drawio`, and `schema.sql`.
