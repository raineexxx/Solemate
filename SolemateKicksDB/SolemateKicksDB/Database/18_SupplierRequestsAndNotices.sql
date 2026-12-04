USE SolemateKicksDB;
GO

/* =====================================================================
   18 - Gaps found when checking the system against the paper

   Run AFTER 17_PurchaseRequisitions.sql. Safe to run more than once.

   1. Paper 3.4.3 / 3.4.6: "a correction or replacement is requested from the supplier" and
      "the system tracks the outstanding quantity and prompts a follow-up".
      The Delivery screen now has an ASK SUPPLIER button. Every request that is sent is logged
      in DeliveryFollowUps (who, when, what) so the follow-up has a record.
   2. Paper 3.1.4: the requester is notified of the decision. With item-by-item approval the
      "approved" message now also lists the items that were NOT approved and why.
   ===================================================================== */

IF OBJECT_ID(N'dbo.DeliveryFollowUps', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DeliveryFollowUps (
        FollowUpId INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DeliveryFollowUps PRIMARY KEY,
        DeliveryId INT NOT NULL CONSTRAINT FK_DelFollowUps_Delivery REFERENCES dbo.Deliveries(DeliveryId),
        Kind       NVARCHAR(40)  NOT NULL,      -- Correction / Follow-up / Correction + Follow-up
        Summary    NVARCHAR(400) NOT NULL,
        SentById   INT NULL CONSTRAINT FK_DelFollowUps_User REFERENCES dbo.AppUsers(UserId),
        DateSent   DATETIME NOT NULL CONSTRAINT DF_DelFollowUps_Date DEFAULT (GETDATE())
    );
END
GO

/* Save one request to the supplier and tell the Head */
CREATE OR ALTER PROCEDURE dbo.usp_DelLogFollowUp
    @DeliveryId INT, @UserId INT, @Kind NVARCHAR(40), @Summary NVARCHAR(400)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AppUsers WHERE UserId = @UserId AND [Role] IN (N'Manager', N'Head'))
        THROW 51030, 'Only the manager or the head can send a request to the supplier.', 1;

    DECLARE @Ref NVARCHAR(40);
    SELECT @Ref = DeliveryRef FROM dbo.Deliveries WHERE DeliveryId = @DeliveryId;
    IF @Ref IS NULL THROW 51031, 'The delivery was not found.', 1;

    BEGIN TRAN;
        INSERT INTO dbo.DeliveryFollowUps (DeliveryId, Kind, Summary, SentById)
        VALUES (@DeliveryId, LEFT(@Kind, 40), LEFT(@Summary, 400), @UserId);

        INSERT INTO dbo.Notifications (ToRole, ToUserId, [Message])
        SELECT N'Head', NULL, LEFT(N'Delivery ' + @Ref + N': ' + u.FullName + N' sent the supplier a request (' + @Kind + N').', 300)
        FROM dbo.AppUsers u WHERE u.UserId = @UserId AND u.[Role] <> N'Head';
    COMMIT;
END
GO

/* The requests already sent for one delivery, newest first */
CREATE OR ALTER PROCEDURE dbo.usp_DelGetFollowUps
    @DeliveryId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT f.Kind, f.Summary, f.DateSent, ISNULL(u.FullName, N'-') AS SentBy
    FROM dbo.DeliveryFollowUps f
    LEFT JOIN dbo.AppUsers u ON u.UserId = f.SentById
    WHERE f.DeliveryId = @DeliveryId
    ORDER BY f.DateSent DESC, f.FollowUpId DESC;
END
GO

/* Requester notification: when only some items were approved, say which were not and why */
CREATE OR ALTER TRIGGER dbo.trg_Requisitions_Notify ON dbo.Requisitions AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- new / re-submitted requisition -> the Head
    INSERT INTO dbo.Notifications (ToRole, ToUserId, [Message])
    SELECT N'Head', NULL, N'Requisition ' + i.RefNo + N' from ' + u.FullName + N' is waiting for your approval.'
    FROM inserted i
    JOIN dbo.AppUsers u ON u.UserId = i.RequestedById
    LEFT JOIN deleted d ON d.RequisitionId = i.RequisitionId
    WHERE i.[Status] = N'Pending' AND (d.RequisitionId IS NULL OR d.[Status] <> N'Pending');

    -- decision -> the requester (partly approved: the rejected items and the reason are included)
    INSERT INTO dbo.Notifications (ToRole, ToUserId, [Message])
    SELECT NULL, i.RequestedById,
           LEFT(N'Your requisition ' + i.RefNo +
                CASE WHEN i.[Status] = N'Approved'
                     THEN N' was approved.' + CASE WHEN i.RejectReason IS NULL OR i.RejectReason = N''
                                                   THEN N'' ELSE N' Not approved: ' + i.RejectReason END
                     ELSE N' was rejected. Reason: ' + ISNULL(i.RejectReason, N'-') END, 300)
    FROM inserted i JOIN deleted d ON d.RequisitionId = i.RequisitionId
    WHERE i.[Status] IN (N'Approved', N'Rejected') AND d.[Status] <> i.[Status];

    -- approved -> the Manager prepares it
    INSERT INTO dbo.Notifications (ToRole, ToUserId, [Message])
    SELECT r.ToRole, NULL, N'Requisition ' + i.RefNo + N' (' + i.Branch + N') was approved. Available stock is reserved - prepare and issue it.'
    FROM inserted i JOIN deleted d ON d.RequisitionId = i.RequisitionId
    CROSS JOIN (VALUES (N'Manager')) r (ToRole)
    WHERE i.[Status] = N'Approved' AND d.[Status] <> N'Approved';
END
GO
