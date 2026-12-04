# What is Solemate Kicks, and how does it run a shoe request? {#solemate-kicks}

Solemate Kicks is a Windows program for a shoe chain. It follows each pair from a branch request through approval, buying, and delivery, until the branch signs for the goods.

- Three roles share one catalog: Cashier, Manager, and Head.[](source:roles)
- The home screen is the requisition list. The other modules open from it.[](source:startup)
- Reserving stock opens a purchase requisition for any quantity still short.[](source:reserve)
- A sale can use only pairs that are not reserved.[](source:sale)

@answer scope="WinForms desktop app and its SQL scripts"
@meta locale=en style=product repo_url=https://github.com/raineexxx/Solemate repo_revision=d16769565dbb4199e593e1dbd0f8a5425d152abd

@source roles title="Role names" path=SolemateKicksDB/SolemateKicksDB/Helper.cs lines=11:16
@source startup title="Startup and login loop" path=SolemateKicksDB/SolemateKicksDB/Program.cs lines=14:43
@source seed title="Demo users and sample catalog" path=SolemateKicksDB/SolemateKicksDB/Database/1_Database.sql lines=68:168
@source items title="Item-by-item approval" path=SolemateKicksDB/SolemateKicksDB/Database/14_ItemApproval.sql lines=4:16
@source reserve title="Reserve stock and open a purchase requisition" path=SolemateKicksDB/SolemateKicksDB/Database/17_PurchaseRequisitions.sql lines=264:306
@source send title="Sending a purchase order creates a delivery" path=SolemateKicksDB/SolemateKicksDB/Database/17_PurchaseRequisitions.sql lines=525:563
@source sale title="A sale spends unreserved stock" path=SolemateKicksDB/SolemateKicksDB/Database/9_Sales.sql lines=80:115
@source branch title="Branch stock tab calls a missing procedure" path=SolemateKicksDB/SolemateKicksDB/IssuanceService.cs lines=117:120
@source prices title="Only the Head may save a supplier price" path=SolemateKicksDB/SolemateKicksDB/Database/17_PurchaseRequisitions.sql lines=158:164
@source quotes title="Quotations screen also enables the Manager" path=SolemateKicksDB/SolemateKicksDB/QuotationsPanel.cs lines=15:32
@source init title="Startup only checks that the database exists" path=SolemateKicksDB/SolemateKicksDB/Helper.cs lines=103:119
@source login title="Password check and hash upgrade" path=SolemateKicksDB/SolemateKicksDB/RequisitionService.cs lines=32:58
@source ack title="When a signature closes the requisition" path=SolemateKicksDB/SolemateKicksDB/Database/16_IssuanceItemApproval.sql lines=169:196

## How does one request get its shoes? {#request-path}

Both branches can happen after a reserve. A request can issue the pairs it has and buy the rest.

A sale is not on this path. It can spend only pairs that are not reserved.[](source:sale)

@workflow id=shoe-cycle title="From a branch request to a closed requisition"
| lane ask | The branch asks |
| lane decide | The head decides |
| lane fill | Fill from stock |
| lane buy | Buy the shortage |
| lane arrive | Goods arrive |
| lane hand | Hand over the pairs |
| request | Create requisition | frontend | ask |
| review | Any line approved? | security | decide |
| revise | Revise or cancel | frontend | ask |
| reserve | Reserve free stock | database | fill |
| pr | Open a purchase request | backend | buy |
| budget | Budget approved? | security | buy |
| hold | Tell the branch | frontend | buy |
| send | Send the order | external | buy |
| inspect | Inspect the delivery | backend | arrive |
| accept | Add accepted pairs | database | arrive |
| issue | Issue the pairs | backend | hand |
| sign | Sign the slip | frontend | hand |
| close | Close the request | backend | hand |
| request > review | |
| review > reserve | yes |
| review > revise | no |
| revise > review | resubmit |
| reserve > issue | has pairs |
| reserve > pr | still short |
| pr > budget | |
| budget > send | yes |
| budget > hold | no |
| hold > budget | retry |
| send > inspect | |
| inspect > accept | accepted |
| accept > reserve | restock |
| issue > sign | |
| sign > close | all signed |

@steps id=request-steps
| s-request | Create requisition | A cashier or a manager adds products and quantities. The number looks like REQ- and the status is Pending. | shoe-cycle | request |
| s-review | Any line approved? | The Head ticks each line. One approved line sets the request to Approved. All rejected sets it to Rejected. | shoe-cycle | review |
| s-revise | Revise or cancel | Only the author can change a pending or rejected request, or cancel it. | shoe-cycle | revise |
| s-reserve | Reserve free stock | The Manager locks free pairs on approved lines so a sale cannot take them. | shoe-cycle | reserve |
| s-pr | Open a purchase request | Each approved line still short becomes a PR- row. Lines already on an open order are skipped. | shoe-cycle | pr |
| s-budget | Budget approved? | The Head approves the buy or holds it. A purchase order is allowed only after approval. | shoe-cycle | budget |
| s-hold | Tell the branch | A hold stores the reason on the original requisition so the branch can read it. | shoe-cycle | hold |
| s-send | Send the order | The Head sends a PO- priced from the supplier list. That insert creates a DEL- delivery. | shoe-cycle | send |
| s-inspect | Inspect the delivery | The Manager records accepted, rejected, and missing pairs. Only a Manager can do this. | shoe-cycle | inspect |
| s-accept | Add accepted pairs | Accepted pairs raise stock and a receiving report. Rejected pairs are logged and stay out of stock. | shoe-cycle | accept |
| s-issue | Issue the pairs | The Manager writes an ISS- slip. Those reserved pairs leave central stock. | shoe-cycle | issue |
| s-sign | Sign the slip | Staff of that branch type the receiver name. The slip becomes Acknowledged. | shoe-cycle | sign |
| s-close | Close the request | The request becomes Closed when every approved line is issued and every slip is signed. | shoe-cycle | close |

| Paper | Number | When it is written |
| --- | --- | --- |
| Requisition | REQ- | A branch asks for pairs |
| Purchase requisition | PR- | Reserve leaves a shortage |
| Purchase order | PO- | The Head approves the budget and picks a supplier |
| Delivery | DEL- | The purchase order is sent |
| Receiving report | RR- | The Manager inspects what arrived |
| Issuance slip | ISS- | Reserved pairs leave central stock |
| Sale | SAL- | A cashier or manager completes a sale |

## Who is allowed to do each job? {#roles}

The database checks the role on each action. Hiding a button is not the only lock.[](source:roles)

| Job | Cashier | Manager | Head |
| --- | --- | --- | --- |
| Create or revise a requisition | Yes, and only their own list | Yes, and they see every branch | No |
| Approve or reject each line | No | No | Yes {good:Each item} |
| Add products or adjust stock | View | Yes {good:Edit} | View |
| Record a sale | Yes, own sales only | Yes | View |
| Reserve stock and issue a slip | No | Yes {good:Only manager} | No |
| Sign an issuance slip | Yes, if their branch matches the slip | Yes, if their branch matches the slip | No |
| Approve a purchase or send the order | No | No | Yes {good:Head only} |
| Inspect a delivery | View | Yes {good:Inspect} | View |
| Edit suppliers | No | Yes | Yes |
| Edit supplier prices | No | Screen allows it {caution:Procedure refuses} | Yes |

A cashier at Main Store sees only requisitions and sales they created. The sample catalog has 7 brands, 84 size rows, and a reorder level of 3. Stock reads OUT at zero, LOW at or under that level, and OK above it.[](source:seed)

## What does each screen change? {#screens}

| Screen | Use | What changes in the data |
| --- | --- | --- |
| Home | Filter requisitions and open the decision | Status, item decision, and a notice to the Head or the author |
| Inventory | See OK, LOW, and OUT, plus movement history | Product rows and stock, but never below the reserved quantity |
| Sales | Build a cart and look up past sales | Stock drops at once. Reserved pairs are not available |
| Issuance | Reserve, issue, sign, and view branch pairs | Reserved quantity, then stock down, then slip Acknowledged |
| Purchasing | Four tabs: purchase requisitions, orders, quotations, suppliers | Budget status, the order, and the price list. Stock does not move |
| Delivery | Record an expected delivery, inspect it, and ask the supplier | Accepted pairs enter stock. Rejected and short pairs are logged |
| Notifications | Messages for this user or this role | Read flags. The home screen asks again every 30 seconds |

Purchasing compares supplier quotes and highlights the lowest complete price. The Head prints the purchase order. Delivery prints a receiving report. A supplier request is stored as a follow-up and the Head is told.[](source:send)

## How is the program put together? {#build}

Each button calls a stored procedure, and that procedure checks the role before it writes.[](source:login)

@architecture id=app-map title="Desktop screens, procedures, and the local database"
| login | Sign in | security |
| home | Requisition home | frontend |
| stock | Stock screens | frontend |
| rules | Stored procedures | backend |
| db | SolemateKicksDB | database |
| paper | Printed documents | external |
| bell | Notifications | messagebus |
| login > rules | password |
| rules > home | session |
| home > stock | open |
| home > rules | requests |
| stock > rules | actions |
| rules > db | tables |
| rules > paper | print |
| rules > bell | on change |
| bell > home | 30 seconds |

@facts id=stack
| App | C# WinForms on .NET Framework 4.7.2 |
| Data access | LINQ to SQL |
| Database | (LocalDB)\MSSQLLocalDB, catalog SolemateKicksDB |
| Passwords | Seed hashes are SHA-256. Login stores a salted PBKDF2 hash after script 11. |

## What should you check on a demo? {#demo}

@facts id=demo-logins
| Cashier | cashier / cashier123, Main Store, Maria Santos |
| Manager | manager / manager123, Main Store, Mark Dela Cruz |
| Head | head / head123, Head Office, Henry Cruz |

@callout id=review-notes level=warning title="The scripts and the screens do not fully match"
Run the SQL scripts before the first login. The startup comment says the app creates the database. The code only checks that it is already there.[](source:init)
Sign-in calls `usp_GetUserForLogin` from script 11. Without that script the current login cannot load a user.[](source:login)
Run script 17 after the earlier module scripts, then script 18. Running an older script afterward replaces the newer procedures.
The Branch stock tab calls `usp_IssGetBranchStock`. No file in Database creates that procedure, so the tab fails when it loads.[](source:branch)
The Quotations screen lets a Manager edit a price. `usp_SupPriceSave` in script 17 allows only the Head, so that save is refused.[](source:prices)

- [ ] Run scripts 1 through 18 in number order, and run 17 and 18 last.
- [ ] Confirm the LocalDB instance `MSSQLLocalDB` exists, then sign in as each demo user.
- [ ] As Head, approve one line and reject another on the same requisition.
- [ ] As Manager, reserve that request and confirm a PR- row appears only for the short lines.
- [ ] As Head, approve the budget, send the PO-, and confirm a DEL- row appears.
- [ ] As Manager, accept part of the delivery and confirm stock rises and the rest is logged.
- [ ] Issue the reserved pairs, sign the slip as Main Store staff, and confirm the request can reach Closed.[](source:ack)
- [ ] Complete a sale for a reserved SKU and confirm the sale is refused.
- [ ] Open Issuance and confirm whether the Branch stock tab errors.
