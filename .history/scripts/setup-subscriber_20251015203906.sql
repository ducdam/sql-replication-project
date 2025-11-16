-- Tạo database Subscriber
USE master;
GO

-- Lấy tên database từ parameter hoặc dùng default
DECLARE @SubscriberDB NVARCHAR(128) = '$(SubscriberDB)';
IF @SubscriberDB = '$' + '(SubscriberDB)'
    SET @SubscriberDB = 'SubscriberDB1';

DECLARE @SQL NVARCHAR(MAX);

-- Tạo database nếu chưa tồn tại
SET @SQL = N'
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = ''' + @SubscriberDB + ''')
BEGIN
    CREATE DATABASE ' + @SubscriberDB + ';
END';
EXEC sp_executesql @SQL;
GO

PRINT 'Subscriber database setup completed successfully!';
GO