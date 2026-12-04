USE SolemateKicksDB;
GO
/* Run BEFORE 17_PurchaseRequisitions.sql, only if 17 said:
   "The table PurchaseRequisitionItems has an old layout and contains rows".
   The old rows were made automatically by 12_PaperAlignment.sql. They are copied to
   PurchaseRequisitionItems_old (nothing is lost), then the old table is dropped so 17 can create the new layout.
   Safe to run more than once. */
IF OBJECT_ID(N'dbo.PurchaseRequisitionItems', N'U') IS NOT NULL
   AND (COL_LENGTH(N'dbo.PurchaseRequisitionItems', N'Id') IS NULL
        OR COL_LENGTH(N'dbo.PurchaseRequisitionItems', N'RequisitionItemId') IS NULL)
BEGIN
    IF OBJECT_ID(N'dbo.PurchaseRequisitionItems_old', N'U') IS NULL
        SELECT * INTO dbo.PurchaseRequisitionItems_old FROM dbo.PurchaseRequisitionItems;
    DROP TABLE dbo.PurchaseRequisitionItems;
    PRINT 'Old PurchaseRequisitionItems copied to PurchaseRequisitionItems_old and dropped. Now run 17_PurchaseRequisitions.sql.';
END
ELSE
    PRINT 'Nothing to do: PurchaseRequisitionItems already has the new layout (or does not exist).';
GO
