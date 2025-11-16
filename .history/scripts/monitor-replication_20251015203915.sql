USE PublisherDB;
GO

PRINT '=== Replication Monitoring Dashboard ===';
PRINT '';

-- Kiểm tra Publication
PRINT '=== Publications ===';
SELECT 
    name AS PublicationName,
    description,
    status,
    sync_method,
    repl_freq AS ReplicationFrequency
FROM syspublications;
GO

PRINT '';

-- Kiểm tra Articles
PRINT '=== Articles ===';
SELECT 
    a.name AS ArticleName,
    p.name AS PublicationName,
    a.type_desc AS ArticleType,
    o.name AS SourceObject
FROM sysarticles a
JOIN syspublications p ON a.pubid = p.pubid
JOIN sys.objects o ON a.objid = o.object_id;
GO

PRINT '';

-- Kiểm tra Subscriptions
PRINT '=== Subscriptions ===';
SELECT 
    p.name AS PublicationName,
    s.subscriber_server AS SubscriberServer,
    s.subscriber_db AS SubscriberDatabase,
    s.status AS SubscriptionStatus,
    s.sync_type,
    s.subscription_type
FROM syssubscriptions s
JOIN syspublications p ON s.pubid = p.pubid
WHERE s.dest_db != 'virtual';
GO

PRINT '';

-- Kiểm tra Agent Status (nếu có)
PRINT '=== Distribution Agent Status ===';
EXEC sp_replmonitorhelppublication 
    @publisher = @@SERVERNAME,
    @publication = 'EmployeePublication';
GO

PRINT '';
PRINT '=== Replication Monitoring Completed ===';
GO