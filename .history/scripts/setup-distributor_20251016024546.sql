-- Sử dụng cơ sở dữ liệu master để thực hiện các thao tác quản trị
USE master;
GO

-- Thêm Distributor cho hệ thống
-- @distributor: Tên của máy chủ Distributor (tên container)
-- @password: Mật khẩu dùng để xác thực các Publisher khi kết nối
EXEC sp_adddistributor @distributor = N'sql-distributor', 
    @password = N'123456aA@';
GO

-- Thêm Distribution Database
-- @database: Tên của cơ sở dữ liệu phân phối
EXEC sp_adddistributiondb @database = N'distribution';
GO
