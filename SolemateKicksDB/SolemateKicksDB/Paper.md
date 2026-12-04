# Solemate stock request

The database is four scripts, in this order: `01_Requisition.sql`, `02_Inventory.sql`, `03_Purchasing.sql`, `04_Delivery.sql`. Only the first script drops the database. The other three are safe to run again.

This replaces section 3.2 of the system analysis. There is no Issuance screen.

## 3.2 From an approved request to the branch

1. A cashier or a manager creates a requisition.
2. The Head approves or rejects each line. One approved line approves the request.
3. The Manager opens Purchasing and reserves free pairs. Pairs that are still short become a purchase requisition. Pairs already in stock do not.
4. The Head approves the budget, chooses the supplier, and sends the purchase order.
5. The Manager receives the delivery. Accepted pairs enter stock. Rejected and missing pairs stay out of stock.
6. The Manager reserves again if the new stock covers the shortage, then releases the reserved pairs to the branch.
7. Release reduces central stock. The stock movement is named with the requisition number.
8. The requisition becomes Closed when every approved line has been released.

Reserve again does not add the same pairs a second time. A sale cannot take pairs that are reserved.

A line that was already issued cannot be released. A line that was already released cannot be issued.

## What each role does

| Step | Cashier | Manager | Head |
| --- | --- | --- | --- |
| Create the requisition | Yes | Yes | No |
| Approve each line | No | No | Yes |
| Reserve and release | No | Yes | No |
| Approve the purchase and send the order | No | No | Yes |
| Receive the delivery | No | Yes | No |
