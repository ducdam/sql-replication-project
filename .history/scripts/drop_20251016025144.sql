USE master;
GO

-- Xóa Publisher (nếu Distributor đã được cấu hình lỗi)
EXEC sp_dropdistpublisher @publisher = N'sql-publisher';
GO

-- Vô hiệu hóa phân phối (nếu đã được cấu hình lỗi)
EXEC sp_dropdistributiondb @database = N'distribution';
EXEC sp_dropdistributor;
GO
