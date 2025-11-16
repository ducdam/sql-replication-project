-- Script: Cấu hình Publisher end-to-end (để tạo publication cho transactional replication)
USE master;
GO
PRINT N'@@SERVERNAME hiện tại:';
SELECT @@SERVERNAME AS server_name;
EXEC sys.sp_helpserver; 
GO
-- Bước 0: Tạo CSDL PublisherDB nếu chưa có
IF DB_ID(N'PublisherDB') IS NULL
BEGIN
    PRINT N'Tạo CSDL PublisherDB...';
    CREATE DATABASE PublisherDB;
END
GO

-- Bước 1: Tạo bảng mẫu nếu chưa có
USE PublisherDB;
IF OBJECT_ID(N'dbo.MyTable', N'U') IS NULL
BEGIN
    PRINT N'Tạo bảng dbo.MyTable...';
    CREATE TABLE dbo.MyTable (
        ID INT NOT NULL PRIMARY KEY,
        Name VARCHAR(100) NOT NULL
    );
    INSERT INTO dbo.MyTable (ID, Name) VALUES (1, 'Hanoi'), (2, 'Saigon');
END
GO

-- Bước 2: Chỉ định Distributor (nếu distributor ở container khác)
-- Lưu ý: Thay @remote_distributor bằng đúng @@SERVERNAME của container distributor
-- Đã đổi @@SERVERNAME thành hostname nên dùng 'sql-distributor'
DECLARE @remote_distributor sysname = N'sql-distributor'; -- @@SERVERNAME = hostname
PRINT N'Chỉ định remote distributor: ' + @remote_distributor;
BEGIN TRY
    EXEC sys.sp_adddistributor @distributor = @remote_distributor, @password = N'123456aA@';
    PRINT N'Đã cấu hình remote distributor cho publisher.';
END TRY
BEGIN CATCH
    PRINT N'Bỏ qua: Có thể distributor đã được chỉ định hoặc tham số chưa khớp.';
END CATCH
GO

-- Bước 3: Bật tính năng publishing cho CSDL PublisherDB
EXEC sys.sp_replicationdboption @dbname = N'PublisherDB', @optname = N'publish', @value = N'true';
GO

-- Bước 4: Tạo Publication (transactional)
DECLARE @publication sysname = N'Pub_MyTable';
IF NOT EXISTS (SELECT 1 FROM syspublications WHERE name = @publication)
BEGIN
    EXEC sys.sp_addpublication @publication = @publication, @status = N'active', @allow_push = N'true', @allow_pull = N'true', @sync_method = N'concurrent', @retention = 0, @repl_freq = N'continuous', @publication_type = 0;
    EXEC sys.sp_addpublication_snapshot @publication = @publication, @frequency_type = 4, @frequency_interval = 1, @frequency_relative_interval = 0, @frequency_recurrence_factor = 0, @frequency_subday = 4, @frequency_subday_interval = 5, @active_start_time_of_day = 0, @active_end_time_of_day = 235959, @active_start_date = 0, @active_end_date = 0;
END
GO

-- Bước 5: Thêm article cho bảng dbo.MyTable
USE PublisherDB;
DECLARE @publication sysname = N'Pub_MyTable';
IF NOT EXISTS (SELECT 1 FROM sysextendedarticlesview WHERE publication = @publication AND object_name = N'MyTable')
BEGIN
    EXEC sys.sp_addarticle @publication = @publication, @article = N'MyTable', @source_owner = N'dbo', @source_object = N'MyTable', @type = N'logbased', @pre_creation_cmd = N'drop';
END
GO

-- Bước 6: (tuỳ chọn) Tạo push subscription về SubscriberDB (nên chạy từ phía Publisher)
-- Cần thay đúng tên subscriber server và DB
-- Lưu ý: @subscriber phải đúng = @@SERVERNAME của container subscriber
-- Đã đổi @@SERVERNAME thành hostname nên dùng 'sql-subscriber'
DECLARE @subscriber sysname = N'sql-subscriber'; -- @@SERVERNAME = hostname
DECLARE @subscriber_db sysname = N'SubscriberDB';
IF NOT EXISTS (
    SELECT 1 FROM syssubscriptions s
    JOIN syspublications p ON p.pubid = s.pubid AND p.name = @publication
)
BEGIN
    EXEC sys.sp_addsubscription
        @publication = @publication,
        @subscriber = @subscriber,
        @destination_db = @subscriber_db,
        @subscription_type = N'Push',
        @sync_type = N'automatic',
        @article = N'all',
        @update_mode = N'read only',
        @offloadagent = 0;
    PRINT N'Đã tạo push subscription.';
END
ELSE
BEGIN
    PRINT N'Bỏ qua: Subscription đã tồn tại hoặc cần kiểm tra.';
END
GO

-- Bước 7: (tuỳ chọn) Tạo Distribution/LogReader agent job tự động (yêu cầu SQL Server Agent)
-- Tham khảo: sp_addpushsubscription_agent nếu cần cấu hình agent chi tiết
-- EXEC sys.sp_addpushsubscription_agent @publication=@publication, @subscriber=@subscriber, @subscriber_db=@subscriber_db,
--     @distributor= N'<distributor_name>', @distributor_security_mode=0, @distributor_login=N'distributor_admin', @distributor_password=N'123456aA@',
--     @job_login = NULL, @job_password = NULL, @subscriber_security_mode = 0, @subscriber_login = N'sa', @subscriber_password = N'123456aA@';
