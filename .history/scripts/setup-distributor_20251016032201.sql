-- Script: Cấu hình Distributor cục bộ theo đúng thứ tự
-- Mục tiêu: Tránh lỗi 18483 bằng cách dùng đúng tên server nội bộ (@@SERVERNAME)

-- Bước 0: Chuyển sang master để thao tác quản trị
USE master;
GO

-- Bước 1: Kiểm tra tên server hiện tại (tham khảo)
--46752d380644
PRINT N'@@SERVERNAME hiện tại:';
SELECT @@SERVERNAME AS server_name;
EXEC sys.sp_helpserver; -- liệt kê server cục bộ và linked servers (nếu có)
GO
-- Bước 2: (tuỳ chọn) Đảm bảo tồn tại login dùng để publisher kết nối sang distributor
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'distributor_admin')
BEGIN
    PRINT N'Tạo login distributor_admin...';
    CREATE LOGIN distributor_admin WITH PASSWORD = N'123456aA@';
END
IF IS_SRVROLEMEMBER('sysadmin', 'distributor_admin') = 0
BEGIN
    EXEC sys.sp_addsrvrolemember @loginame = N'distributor_admin', @rolename = N'sysadmin';
END
GO

-- Bước 3: Cấu hình Distributor cho chính instance hiện tại
-- Lưu ý: @distributor phải trùng với @@SERVERNAME nếu Distributor đặt tại local
DECLARE @local sysname = @@SERVERNAME;
PRINT N'Đang cấu hình Distributor cho server: ' + @local;
BEGIN TRY
    EXEC sys.sp_adddistributor @distributor = @local,
        @password = N'123456aA@';
    PRINT N'Đã cấu hình Distributor nội bộ.';
END TRY
BEGIN CATCH
    PRINT N'Bỏ qua: Có thể Distributor đã được cấu hình (hoặc lỗi nhẹ).';
END CATCH
GO

-- Bước 4: Tạo Distribution Database (nếu chưa có)
-- Có thể tuỳ chỉnh tên CSDL phân phối nếu cần
BEGIN TRY
    EXEC sys.sp_adddistributiondb @database = N'distribution';
    PRINT N'Đã tạo CSDL distribution.';
END TRY
BEGIN CATCH
    IF DB_ID(N'distribution') IS NOT NULL
        PRINT N'Bỏ qua: CSDL distribution đã tồn tại.';
    ELSE
        PRINT N'Không thể tạo distribution DB, vui lòng kiểm tra lỗi chi tiết.';
END CATCH
GO

-- Bước 5: Thiết lập thư mục snapshot (tùy chọn, hữu ích cho agent)
-- Lưu ý: Trên container Linux, thư mục gợi ý là /var/opt/mssql/ReplData
BEGIN TRY
    EXEC sys.sp_changedistributor_property @property = N'working_directory', @value = N'/var/opt/mssql/ReplData';
    PRINT N'Đã đặt working_directory = /var/opt/mssql/ReplData';
END TRY
BEGIN CATCH
    PRINT N'Bỏ qua: Không thể đặt working_directory (không nghiêm trọng).';
END CATCH
GO

-- Bước 6: Đăng ký Publisher tại Distributor (BẮT BUỘC với remote distributor)
-- Quan trọng: @publisher phải đúng = @@SERVERNAME của container publisher
-- Nếu bạn đã đổi tên server nội bộ của publisher là "sql-publisher", giữ nguyên biến dưới đây
-- Nếu chưa, hãy chạy trên PUBLISHER: SELECT @@SERVERNAME và thay vào biến @publisher
DECLARE @publisher sysname = N'cc8ed1711d95'; -- @@SERVERNAME từ publisher container
PRINT N'Đăng ký Publisher tại Distributor: ' + @publisher;
BEGIN TRY
    EXEC sys.sp_adddistpublisher
        @publisher = @publisher,
        @distribution_db = N'distribution',
        @security_mode = 0,                -- SQL Auth
        @login = N'distributor_admin',
        @password = N'123456aA@',
        @working_directory = N'/var/opt/mssql/ReplData';
    PRINT N'Đã đăng ký distpublisher.';
END TRY
BEGIN CATCH
    PRINT N'Bỏ qua: Có thể distpublisher đã tồn tại hoặc tham số chưa đúng.';
END CATCH
GO

-- Gợi ý: Hãy bật SQL Server Agent trong container (cần cho Snapshot/Distribution Agent)
-- Docker: thêm biến môi trường MSSQL_AGENT_ENABLED=true cho publisher và distributor

-- Tham khảo (KHÔNG TỰ ĐỘNG CHẠY): Nếu bạn thực sự muốn tên server nội bộ là 'sql-distributor'
-- 1) Chạy đoạn dưới trên instance, sau đó PHẢI khởi động lại dịch vụ/container SQL Server
-- 2) Chạy lại script này từ đầu
--
-- DECLARE @old sysname = @@SERVERNAME;
-- EXEC sys.sp_dropserver @server = @old, @droplogins = 'droplogins';
-- EXEC sys.sp_addserver  @server = N'sql-distributor', @local = 'local';
-- -- Sau đó: khởi động lại container SQL Server rồi chạy lại script cấu hình

