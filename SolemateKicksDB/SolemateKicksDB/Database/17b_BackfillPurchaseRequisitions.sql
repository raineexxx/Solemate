USE SolemateKicksDB;
GO
/* Run AFTER 17_PurchaseRequisitions.sql finished without errors.
   Rebuilds the purchase requisition items (the shortage) of every approved requisition. Safe to run more than once. */
DECLARE @r INT;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT RequisitionId FROM dbo.Requisitions WHERE [Status] = N'Approved' ORDER BY RequisitionId;
OPEN c;
FETCH NEXT FROM c INTO @r;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC dbo.usp_PurEnsurePR @r;
    FETCH NEXT FROM c INTO @r;
END
CLOSE c;
DEALLOCATE c;
GO
