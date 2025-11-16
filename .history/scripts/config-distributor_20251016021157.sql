-- Cấu hình Distributor
EXEC sp_adddistributor @distributor = 'sql-distributor', @password = N'123456aA@';
EXEC sp_adddistributiondb @database = N'distribution';
GO
