# How should the four Solemate updates be done? {#wave-plan}

Do the work in four waves, and retest the earlier waves after each one. Fix the price list first, add a second reserve action, replace Issuance only after that path passes, and fold the SQL last.

- The empty supplier list is the procedure script 17 left in place. The screen sends supplier id 0, and that procedure returns no rows.[](source:newlist)
- Issuance is the only screen that reserves stock and opens a purchase requisition.[](source:reserve)
- The analysis paper is not in this repo. The code still follows its reserve, slip, and signature flow.[](source:paper)
- There are 21 SQL files, and later files replace earlier procedures. A merge has to keep the last definition.

@answer scope="Four planned updates, tested one wave at a time"
@meta locale=en style=product repo_url=https://github.com/raineexxx/Solemate repo_revision=d16769565dbb4199e593e1dbd0f8a5425d152abd

@source newlist title="Price list requires an exact supplier id" path=SolemateKicksDB/SolemateKicksDB/Database/17_PurchaseRequisitions.sql lines=142:155
@source oldlist title="Id 0 lists every supplier" path=SolemateKicksDB/SolemateKicksDB/Database/11_PurchasingUpgrade.sql lines=133:146
@source seed title="Sample price for every product" path=SolemateKicksDB/SolemateKicksDB/Database/11_PurchasingUpgrade.sql lines=50:59
@source reserve title="Issuance calls the reserve procedure" path=SolemateKicksDB/SolemateKicksDB/IssuanceService.cs lines=93:97
@source paper title="Paper 3.2 issuance flow" path=SolemateKicksDB/SolemateKicksDB/Database/10_Issuance.sql lines=1:8
@source pricesave title="Only the Head may save a price" path=SolemateKicksDB/SolemateKicksDB/Database/17_PurchaseRequisitions.sql lines=158:164

## In what order should the waves run? {#order}

Each wave changes one behavior. The next wave starts only after that wave's checks pass.

@workflow id=wave-order title="Four waves, with a test before the next change"
| lane fix | Wave 1 |
| lane move | Wave 2 |
| lane replace | Wave 3 |
| lane fold | Wave 4 |
| list | Fix the price list | backend | fix |
| test1 | Retest quotations | external | fix |
| reserve | Add a reserve action | backend | move |
| test2 | Retest reserve | external | move |
| paper | Rewrite the paper | frontend | replace |
| release | Release to the branch | backend | replace |
| test3 | Retest the new path | external | replace |
| drop | Remove Issuance | frontend | replace |
| gone | Retest with it gone | external | replace |
| four | Write four SQL files | database | fold |
| test4 | Fresh database test | external | fold |
| list > test1 | |
| test1 > reserve | pass |
| reserve > test2 | |
| test2 > paper | pass |
| paper > release | |
| release > test3 | |
| test3 > drop | pass |
| drop > gone | |
| gone > four | pass |
| four > test4 | |

@steps id=wave-steps
| s-list | Fix the price list | Restore supplier id 0 in the final price-list procedure. Keep the sample prices. | wave-order | list |
| s-test1 | Retest quotations | Count All suppliers, then each named supplier. Reserve one request from Issuance to prove it still works. | wave-order | test1 |
| s-reserve | Add a reserve action | Purchasing calls the same reserve procedure. Leave the Issuance screen up. | wave-order | reserve |
| s-test2 | Retest reserve | Run reserve twice and confirm the reserved quantity does not double. A sale of a reserved pair is refused. | wave-order | test2 |
| s-paper | Rewrite the paper | Write the new section 3.2 before any screen is deleted. | wave-order | paper |
| s-release | Release to the branch | One action deducts reserved pairs and can close the request. It must refuse a line already issued. | wave-order | release |
| s-test3 | Retest the new path | Walk one request from approval to close on the new path. The old screen is still present. | wave-order | test3 |
| s-drop | Remove Issuance | Remove the button, form, and service only after the new path has passed. | wave-order | drop |
| s-gone | Retest with it gone | Repeat the full request. Confirm the Issuance button is gone and close still happens. | wave-order | gone |
| s-four | Write four SQL files | Keep the last procedure body. Do not paste the 21 files together. | wave-order | four |
| s-test4 | Fresh database test | Run the four files on an empty database, twice, then repeat the wave 1 to 3 checks. | wave-order | test4 |

| Wave | You may change | Leave alone |
| --- | --- | --- |
| 1 | The price-list procedure and its sample rows | Issuance, the paper, every other script |
| 2 | One Purchasing action that reserves stock | The Issuance screen, the close rule, the file split |
| 3 | The paper, then release, then the Issuance screen | The price-list filter and the four-file split |
| 4 | Four SQL files taken from the passing code | Screen behavior |

@callout id=db-copy level=warning title="Test on a second database"
`1_Database.sql` drops `SolemateKicksDB`. Point every wave at a second catalog.
If you aim the app at that copy, set `App.config` back to `SolemateKicksDB` when the test ends.

## What does wave 1 change, and how do you test it? {#wave-1}

Change only the price list. Seven brands, three styles, and four sizes make 84 products. The seed prices those products for three suppliers, which is 252 rows.[](source:seed)

Script 17 is the procedure that remains, and it keeps a row only when the supplier id matches. All suppliers sends 0, so the grid is empty.[](source:newlist) Put back the script 11 rule: an id of 0 lists every supplier.[](source:oldlist)

- [ ] On the copy database, open Quotations and choose All suppliers. Expect 252 rows.
- [ ] Choose Olem Shoe Corp. Expect 84 rows, and every row is that supplier.
- [ ] Repeat for Dong Hung and for Clarco. Expect 84 rows each.
- [ ] As Head, add one quote, refresh, and see that row. Delete it and see it gone.
- [ ] As Cashier, confirm the edit buttons stay hidden.
- [ ] As Manager, save a price and record the error. Script 17 allows only the Head. Do not change that rule in this wave.[](source:pricesave)
- [ ] Open Issuance and reserve one approved request. That path must still succeed.
- [ ] Set the connection string back if you pointed the app at the copy.

## What does wave 2 add while Issuance stays? {#wave-2}

Add a Purchasing action that calls `usp_IssReserve`. Both screens must use that procedure. A second copy of the reserve logic will count the same pairs twice.

A request can issue the pairs it has and buy the rest. The diagram is the path you are aiming at. Wave 2 builds only the reserve and the purchase. Release comes in wave 3.

@workflow id=target-path title="Request path after Issuance is gone"
| lane ask | The head decides |
| lane stock | Use stock on hand |
| lane buy | Buy the shortage |
| lane hand | Hand pairs to the branch |
| approve | Approve each line | security | ask |
| hold | Reserve free pairs | database | stock |
| pr | Open the purchase | backend | buy |
| recv | Receive the goods | backend | buy |
| give | Release to the branch | frontend | hand |
| done | Close the request | backend | hand |
| approve > hold | |
| hold > give | has pairs |
| hold > pr | still short |
| pr > recv | |
| recv > hold | restock |
| give > done | all out |

- [ ] As Manager, run the new Purchasing action on an approved request. Free pairs become reserved.
- [ ] A purchase requisition appears only for lines that are still short.
- [ ] Run the same action again. Reserved quantity does not increase a second time.
- [ ] As Cashier, sell a reserved SKU. The sale is refused.
- [ ] Reserve a different request from the old Issuance screen. It still works.
- [ ] Repeat the wave 1 counts: 252, then 84 for each seeded supplier.

## What has to pass before Issuance is deleted? {#wave-3}

Write the new section 3.2 before you remove the screen. The paper is not in this repo, so add that file or edit the copy you already have. The code still describes reserve, a slip, a signature, and then Closed.[](source:paper)

Release deducts reserved pairs and closes the request when every approved line has been handed over. A line already issued cannot be released. A line already released cannot be issued.

- [ ] The paper names reserve, purchase, delivery, release, and close. It no longer tells the reader to open Issuance.
- [ ] Release one reserved line. Central stock drops by that quantity, and the movement names the request.
- [ ] Try to issue that same line from Issuance. The action is refused.
- [ ] Try to release a line that Issuance already issued. The action is refused.
- [ ] Finish every approved line and confirm the request becomes Closed.
- [ ] Only then remove the Issuance button, `IssuanceForm`, and `IssuanceService`.
- [ ] With the button gone, repeat approval, reserve, a short purchase, delivery, release, and close.
- [ ] Repeat the wave 1 counts and the wave 2 double-reserve check.

## How do you cut 21 scripts down to four? {#wave-4}

Start this wave only after the app has passed wave 3. Copy the last body of each procedure. Do not paste the 21 files together, because an older body would replace a newer one.

Sales stays in the Inventory file. Your four names do not include sales, and a sale is what spends stock that is not reserved. Only the first file may drop the database. The other three must be safe to run again.

| File | What it holds | What it must not do |
| --- | --- | --- |
| Requisition | Users, requisitions, item approval, request notices | Drop tables created by a later file |
| Inventory | Brands, products, stock movements, sales | Own purchasing or delivery |
| Purchasing | Suppliers, prices, purchase requisitions, orders, reserve | Receive goods into stock |
| Delivery | Expected deliveries, inspection, follow-up, release | Create the price list |

- [ ] On an empty second database, run the four files in that order.
- [ ] Run the same four files again. The second run does not fail.
- [ ] Sign in as cashier, manager, and head. Repeat the wave 1, 2, and 3 checks on this empty database.
- [ ] Compare procedure names with the database that passed wave 3. A missing `usp_` name is a failed merge.
- [ ] If release replaced slips, unused issuance procedures are dropped here, not in an earlier wave.
- [ ] Set `App.config` back to `SolemateKicksDB` when the copy test is finished.
