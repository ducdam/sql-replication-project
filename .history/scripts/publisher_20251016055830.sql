USE master;
GO

-- Bật agent
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'Agent XPs', 1;
RECONFIGURE;
GO

-- Tạo DB mẫu
CREATE DATABASE TestDB;
GO

USE TestDB;
CREATE TABLE Products (
    Id INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(100),
    Price DECIMAL(10,2)
);
INSERT INTO Products (Name, Price)
VALUES ('Drill', 120.00), ('Hammer', 75.50);
GO

USE master;
GO

-- Gỡ bỏ cơ sở dữ liệu phân phối
EXEC sp_dropdistributiondb @database = N'distribution';
GO

-- Gỡ bỏ Distributor
EXEC sp_dropdistributor;
GO

-- Cấu hình Distributor mới
EXEC sp_adddistributor @distributor = 'sql_publisher', @password = N'YourStrong@Pass';
EXEC sp_adddistributiondb @database = N'distribution', 
    @data_folder = N'/var/opt/mssql/data', 
    @log_folder = N'/var/opt/mssql/data';
EXEC sp_adddistpublisher 
    @publisher = 'sql_publisher', 
    @distribution_db = N'distribution', 
    @working_directory = N'/var/opt/mssql/ReplData', 
    @security_mode = 1;
GO

-- Tạo Publication
USE TestDB;
EXEC sp_replicationdboption @dbname = N'TestDB', @optname = N'publish', @value = N'true';
EXEC sp_addpublication 
    @publication = N'TestDB_Pub', 
    @status = N'active', 
    @allow_push = N'true', 
    @allow_pull = N'true', 
    @sync_method = N'concurrent', 
    @repl_freq = N'continuous', 
    @description = N'Test Publication';
EXEC sp_addpublication_snapshot @publication = N'TestDB_Pub', @frequency_type = 1;
GO

-- Add article
EXEC sp_addarticle 
    @publication = N'TestDB_Pub', 
    @article = N'Products', 
    @source_object = N'Products';
GO

USE TestDB;
EXEC sp_addsubscription 
    @publication = N'TestDB_Pub',
    @subscriber = N'sql_subscriber',
    @destination_db = N'TestDB',
    @subscription_type = N'Push',
    @sync_type = N'automatic';
GO

-- Tạo/đảm bảo Distribution Agent cho push subscription và chạy snapshot
-- Dọn subscription agent cũ nếu tồn tại (không lỗi nếu không có)
BEGIN TRY
    EXEC sp_droppushsubscription_agent 
        @publication    = N'TestDB_Pub',
        @subscriber     = N'sql_subscriber',
        @subscriber_db  = N'TestDB';
END TRY
BEGIN CATCH
    PRINT 'Info: sp_droppushsubscription_agent skipped: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Tạo lại push subscription agent (đẩy liên tục)
EXEC sp_addpushsubscription_agent
    @publication                 = N'TestDB_Pub',
    @subscriber                  = N'sql_subscriber',
    @subscriber_db               = N'TestDB',
    @subscriber_security_mode    = 0,                 -- SQL Auth
    @subscriber_login            = N'sa',
    @subscriber_password         = N'YourStrong@Pass',
    @frequency_type              = 64,                -- liên tục
    @frequency_interval          = 1,
    @frequency_subday            = 4,                 -- phút
    @frequency_subday_interval   = 5,
    @active_start_time_of_day    = 0;
GO

-- Khởi tạo và chạy snapshot để tạo schema và dữ liệu ban đầu
EXEC sp_startpublication_snapshot @publication = N'TestDB_Pub';
GO


INSERT INTO Products (Name, Price) VALUES ('Saw', 65.00);
