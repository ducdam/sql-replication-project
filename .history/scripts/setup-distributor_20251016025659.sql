-- Script: Cấu hình Distributor cục bộ theo đúng thứ tự
-- Mục tiêu: Tránh lỗi 18483 bằng cách dùng đúng tên server nội bộ (@@SERVERNAME)

-- Bước 0: Chuyển sang master để thao tác quản trị
USE master;
GO

-- Bước 1: Kiểm tra tên server hiện tại (tham khảo)
PRINT N'@@SERVERNAME hiện tại:';
SELECT @@SERVERNAME AS server_name;
EXEC sys.sp_helpserver; -- liệt kê server cục bộ và linked servers (nếu có)
GO

-- Bước 2: Cấu hình Distributor cho chính instance hiện tại
-- Lưu ý: @distributor phải trùng với @@SERVERNAME nếu Distributor đặt tại local
DECLARE @local sysname = @@SERVERNAME;
PRINT N'Đang cấu hình Distributor cho server: ' + @local;
EXEC sys.sp_adddistributor @distributor = @local,
    @password = N'123456aA@';
GO

-- Bước 3: Tạo Distribution Database (nếu chưa có)
-- Có thể tuỳ chỉnh tên CSDL phân phối nếu cần
EXEC sys.sp_adddistributiondb @database = N'distribution';
GO

-- Tham khảo (KHÔNG TỰ ĐỘNG CHẠY): Nếu bạn thực sự muốn tên server nội bộ là 'sql-distributor'
-- 1) Chạy đoạn dưới trên instance, sau đó PHẢI khởi động lại dịch vụ/container SQL Server
-- 2) Chạy lại script này từ đầu
--
-- DECLARE @old sysname = @@SERVERNAME;
-- EXEC sys.sp_dropserver @server = @old, @droplogins = 'droplogins';
-- EXEC sys.sp_addserver  @server = N'sql-distributor', @local = 'local';
-- -- Sau đó: khởi động lại container SQL Server rồi chạy lại script cấu hình

