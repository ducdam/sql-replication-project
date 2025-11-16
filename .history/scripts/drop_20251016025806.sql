USE master;
GO

-- Dọn cấu hình Replication theo thứ tự an toàn, có điều kiện

PRINT N'Bước 1: Gỡ Publisher (nếu có)';
BEGIN TRY
	-- Gỡ liên kết publisher khỏi distributor (nếu đã đăng ký)
	EXEC sys.sp_dropdistpublisher @publisher = N'sql-publisher';
END TRY
BEGIN CATCH
	PRINT N'Bỏ qua: sp_dropdistpublisher có thể không tồn tại hoặc chưa cấu hình.';
END CATCH
GO

PRINT N'Bước 2: Xoá Distribution Database nếu tồn tại';
IF DB_ID(N'distribution') IS NOT NULL
BEGIN
	EXEC sys.sp_dropdistributiondb @database = N'distribution';
END
ELSE
BEGIN
	PRINT N'Bỏ qua: CSDL distribution chưa tồn tại.';
END
GO

PRINT N'Bước 3: Gỡ Distributor (nếu đã cài đặt)';
DECLARE @distributor sysname, @distrib_db sysname, @installed bit;
EXEC sys.sp_get_distributor
	 @distributor = @distributor OUTPUT,
	 @distribdb   = @distrib_db  OUTPUT,
	 @installed   = @installed   OUTPUT;

IF @installed = 1
BEGIN
	EXEC sys.sp_dropdistributor @no_checks = 1, @ignore_distributor = 1;
END
ELSE
BEGIN
	PRINT N'Bỏ qua: Chưa cài đặt Distributor trên instance này.';
END
GO

PRINT N'Thông tin server để kiểm tra:';
SELECT @@SERVERNAME AS server_name;
EXEC sys.sp_helpserver;
