IF DB_ID(N'TestDB') IS NULL
	CREATE DATABASE TestDB;
GO

-- Không tạo bảng ở Subscriber; snapshot/agent sẽ tạo schema và dữ liệu.
-- Sau khi snapshot áp dụng xong, có thể kiểm tra thủ công:
USE TestDB;
SELECT TOP 5 * FROM dbo.Products;
GO


SELECT * FROM Products;
