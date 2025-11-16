-- Script: Chuẩn bị SubscriberDB và (tùy chọn) tạo subscription push
USE master;
GO
PRINT N'@@SERVERNAME hiện tại:2e20296ccb5d';
SELECT @@SERVERNAME AS server_name;
EXEC sys.sp_helpserver; 
GO
-- Bước 0: Tạo CSDL SubscriberDB nếu chưa có
IF DB_ID(N'SubscriberDB') IS NULL
BEGIN
    PRINT N'Tạo CSDL SubscriberDB...';
    CREATE DATABASE SubscriberDB;
END
GO

-- Gợi ý: Tạo push subscription từ phía Publisher (trong setup-publisher.sql)
-- Nếu muốn tạo pull subscription từ Subscriber, dùng sp_addpullsubscription và sp_addpullsubscription_agent
-- Ví dụ pull (tham khảo, cần chỉnh tham số tên server/DB):
-- EXEC sys.sp_addpullsubscription @publisher = N'<publisher_name>', @publication = N'Pub_MyTable', @publisher_db = N'PublisherDB', @independent_agent = N'true';
-- EXEC sys.sp_addpullsubscription_agent @publisher = N'<publisher_name>', @publisher_db = N'PublisherDB', @publication = N'Pub_MyTable', @distributor = N'<distributor_name>', @distributor_security_mode = 0, @distributor_login = N'distributor_admin', @distributor_password = N'123456aA@', @use_ftp = N'false', @frequency_type = 4, @frequency_interval = 1, @frequency_subday = 4, @frequency_subday_interval = 5, @active_start_time_of_day = 0;
