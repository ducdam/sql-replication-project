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

-- Cấu hình Distributor
USE master;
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
