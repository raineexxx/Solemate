# Solemate Kicks

Windows desktop system for a shoe chain. A branch asks for pairs, the Head approves each line, free stock is reserved, a shortage is purchased, the Manager inspects the delivery, and reserved pairs are released to the branch.

The app does not create the database. It only checks that `SolemateKicksDB` exists and that the procedures are there. The connection is LocalDB `(localdb)\MSSQLLocalDB`, catalog `SolemateKicksDB`, in `App.config`.

## Build the database

Run these in order, in SQL Server:

1. `Database\01_Requisition.sql`
2. `Database\02_Inventory.sql`
3. `Database\03_Purchasing.sql`
4. `Database\04_Delivery.sql`

Only the first script drops `SolemateKicksDB`. The other three can be run again. Brands and products are created in the first script because a requisition line has to point at a shoe. Stock movements and sales are in the second script.

| Script | What it holds |
| --- | --- |
| `01_Requisition.sql` | Users, brands, products, requisitions, item approval, request notices |
| `02_Inventory.sql` | Stock movements and sales |
| `03_Purchasing.sql` | Suppliers, prices, purchase requisitions, orders, reserve |
| `04_Delivery.sql` | Expected deliveries, inspection, supplier follow-up, release |

There is no Issuance screen and there are no issuance slips.

## Sign in

| Username | Password | Person | Role | Branch |
| --- | --- | --- | --- | --- |
| cashier | cashier123 | Maria Santos | Cashier | Main Store |
| manager | manager123 | Mark Dela Cruz | Manager | Main Store |
| head | head123 | Henry Cruz | Head | Head Office |

A cashier sees only their own requisitions and sales. The first login upgrades the stored password hash.

## Screens

The main window has Inventory, Sales, Purchasing, and Delivery.

| Screen | Who uses it | What it does |
| --- | --- | --- |
| Inventory | Manager edits stock | Brands, products, stock level, stock movements |
| Sales | Cashier | Sells pairs that are not reserved. The sale reduces stock immediately |
| Purchasing | Manager reserves and releases. Head buys | Price list, reserve, release, purchase requisitions, purchase orders |
| Delivery | Manager | Expected deliveries, inspection, receiving report, supplier follow-up |

On the price list, **All suppliers** asks for supplier id 0 and returns every supplier. Each named supplier returns only that supplier. The Head saves a price. A Manager can open the price row, and the save is refused.

## 3.2 From an approved request to the branch

1. A cashier or a manager creates a requisition. The Head is notified.
2. The Head approves or rejects each line. One approved line approves the request. If every line is rejected, the request is rejected.
3. As soon as the request is approved, free pairs on the approved lines are reserved. The shortage becomes a purchase requisition. Pairs already in stock are not put on that requisition. A rejected line is never reserved.
4. The Manager can reserve again from Purchasing. A second reserve does not add the same pairs again. It picks up stock that arrived later.
5. The Head approves or holds the budget, chooses the supplier, and sends the purchase order. Sending the order creates the expected delivery.
6. The Manager receives the delivery. Accepted pairs enter stock. Rejected and missing pairs stay out. Receiving reserves the new free pairs for the request.
7. The Manager releases the reserved pairs to the branch. Central stock drops. The stock movement is named with the requisition number, such as `Released REQ-...`.
8. The requisition becomes Closed when every approved line has been released.

A sale cannot take pairs that are reserved. Releasing the same pairs again is refused. There is no separate issue step.

## What each role does

| Step | Cashier | Manager | Head |
| --- | --- | --- | --- |
| Create or revise a requisition | Own requests | Yes | No |
| Approve or reject each line | No | No | Yes |
| Reserve and release | No | Yes | No |
| Edit a supplier price | No | No | Yes |
| Approve the purchase and send the order | No | No | Yes |
| Receive the delivery | No | Yes | No |
| Record a sale | Yes | No | No |
