-- Tạo đăng nhập từ xa cho distributor_admin
CREATE LOGIN distributor_admin WITH PASSWORD = '123456aA@'; 
GO

-- Gán quyền cho distributor_admin
EXEC sp_addsrvrolemember 'distributor_admin', 'sysadmin'; 
GO

-- Cấu hình Distributor
EXEC sp_adddistributor @distributor = 'sql-distributor', @password = N'123456aA@';
EXEC sp_adddistributiondb @database = N'distribution';
GO
