USE master;
GO

-- Bật SQL Server Agent (cần thiết cho replication)
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
GO

EXEC sp_configure 'Agent XPs', 1;
RECONFIGURE;
GO

-- Bỏ dùng xp_cmdshell để tạo thư mục vì có thể không được hỗ trợ ở edition hiện tại.
-- Sử dụng thư mục mặc định có sẵn cho working_directory: /var/opt/mssql/data

-- Cấu hình Distributor (idempotent - Publisher cũng là Distributor)
DECLARE @srv SYSNAME = @@SERVERNAME;

-- Luôn thử khởi tạo Distributor (bỏ qua nếu đã tồn tại)
BEGIN TRY
    EXEC sp_adddistributor @distributor = @srv, @password = N'123456aA@';
END TRY BEGIN CATCH END CATCH;

-- Tạo hoặc sửa distribution DB
IF DB_ID(N'distribution') IS NULL
BEGIN
    EXEC sp_adddistributiondb 
        @database = N'distribution',
        @data_folder = N'/var/opt/mssql/data',
        @log_folder = N'/var/opt/mssql/data',
        @log_file_size = 2,
        @min_distretention = 0,
        @max_distretention = 72,
        @history_retention = 48,
        @security_mode = 1;
END
ELSE
BEGIN
    -- Nếu DB tồn tại nhưng thiếu bảng hệ thống, recreate cho sạch (môi trường Docker/dev)
    IF OBJECT_ID(N'distribution.dbo.MSdistpublishers') IS NULL
    BEGIN
        PRINT 'Distribution DB exists but missing replication objects. Recreating distribution DB...';
        BEGIN TRY EXEC sp_dropdistributiondb @database = N'distribution' END TRY BEGIN CATCH END CATCH;
        EXEC sp_adddistributiondb 
            @database = N'distribution',
            @data_folder = N'/var/opt/mssql/data',
            @log_folder = N'/var/opt/mssql/data',
            @log_file_size = 2,
            @min_distretention = 0,
            @max_distretention = 72,
            @history_retention = 48,
            @security_mode = 1;
    END
    ELSE
    BEGIN
        PRINT 'Distribution database already exists and looks healthy.';
    END
END
GO

-- Đăng ký hoặc cập nhật Publisher với Distributor và working_directory hợp lệ
-- Đảm bảo bảng metadata đã sẵn sàng trước khi đăng ký publisher
IF OBJECT_ID(N'distribution.dbo.MSdistpublishers') IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM distribution.dbo.MSdistpublishers WHERE name = @@SERVERNAME)
BEGIN
    EXEC sp_adddistpublisher 
        @publisher = @@SERVERNAME,
        @distribution_db = N'distribution',
        @security_mode = 1,
        @working_directory = N'/var/opt/mssql/data',
        @trusted = N'false',
        @thirdparty_flag = 0,
        @publisher_type = N'MSSQLSERVER';
END
ELSE
BEGIN
    -- Cập nhật working_directory nếu metadata sẵn sàng; nếu chưa sẵn sàng thì bỏ qua
    IF OBJECT_ID(N'distribution.dbo.MSdistpublishers') IS NOT NULL
    BEGIN
        EXEC sp_changedistpublisher 
            @publisher = @@SERVERNAME,
            @property = N'working_directory',
            @value = N'/var/opt/mssql/data';
    END
END
GO

-- Tạo database Publisher
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'PublisherDB')
BEGIN
    CREATE DATABASE PublisherDB;
END
GO

USE PublisherDB;
GO

-- Tạo bảng mẫu để replicate
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Employees')
BEGIN
    CREATE TABLE Employees (
        EmployeeID INT PRIMARY KEY IDENTITY(1,1),
        FirstName NVARCHAR(50) NOT NULL,
        LastName NVARCHAR(50) NOT NULL,
        Email NVARCHAR(100),
        Department NVARCHAR(50),
        Salary DECIMAL(10,2),
        CreatedDate DATETIME DEFAULT GETDATE(),
        ModifiedDate DATETIME DEFAULT GETDATE()
    );
END
GO

-- Insert dữ liệu mẫu
IF NOT EXISTS (SELECT * FROM Employees)
BEGIN
    INSERT INTO Employees (FirstName, LastName, Email, Department, Salary)
    VALUES 
        ('John', 'Doe', 'john.doe@example.com', 'IT', 75000),
        ('Jane', 'Smith', 'jane.smith@example.com', 'HR', 65000),
        ('Mike', 'Johnson', 'mike.johnson@example.com', 'Sales', 70000),
        ('Sarah', 'Williams', 'sarah.williams@example.com', 'Marketing', 68000),
        ('Tom', 'Brown', 'tom.brown@example.com', 'IT', 72000);
END
GO

-- Bật replication trên database
USE master;
GO

EXEC sp_replicationdboption 
    @dbname = N'PublisherDB',
    @optname = N'publish',
    @value = N'true';
GO

USE PublisherDB;
GO

-- Tạo transactional publication
EXEC sp_addpublication 
    @publication = N'EmployeePublication',
    @description = N'Transactional publication for Employee data replication',
    @sync_method = N'concurrent',
    @retention = 0,
    @allow_push = N'true',
    @allow_pull = N'true',
    @allow_anonymous = N'false',
    @enabled_for_internet = N'false',
    @snapshot_in_defaultfolder = N'true',
    @compress_snapshot = N'false',
    @ftp_port = 21,
    @ftp_login = N'anonymous',
    @allow_subscription_copy = N'false',
    @add_to_active_directory = N'false',
    @repl_freq = N'continuous',
    @status = N'active',
    @independent_agent = N'true',
    @immediate_sync = N'true',
    @allow_sync_tran = N'false',
    @autogen_sync_procs = N'false',
    @allow_queued_tran = N'false',
    @allow_dts = N'false',
    @replicate_ddl = 1,
    @allow_initialize_from_backup = N'false',
    @enabled_for_p2p = N'false',
    @enabled_for_het_sub = N'false';
GO

-- Thêm bảng Employees vào publication
EXEC sp_addarticle 
    @publication = N'EmployeePublication',
    @article = N'Employees',
    @source_owner = N'dbo',
    @source_object = N'Employees',
    @type = N'logbased',
    @description = N'Employee table article for replication',
    @creation_script = NULL,
    @pre_creation_cmd = N'drop',
    @schema_option = 0x000000000803509F,
    @identityrangemanagementoption = N'manual',
    @destination_table = N'Employees',
    @destination_owner = N'dbo',
    @status = 16,
    @vertical_partition = N'false',
    @ins_cmd = N'CALL [sp_MSins_dboEmployees]',
    @del_cmd = N'CALL [sp_MSdel_dboEmployees]',
    @upd_cmd = N'SCALL [sp_MSupd_dboEmployees]',
    @filter_clause = NULL;
GO

-- Tạo snapshot agent job
EXEC sp_addpublication_snapshot 
    @publication = N'EmployeePublication',
    @frequency_type = 1,
    @frequency_interval = 0,
    @frequency_relative_interval = 0,
    @frequency_recurrence_factor = 0,
    @frequency_subday = 0,
    @frequency_subday_interval = 0,
    @active_start_time_of_day = 0,
    @active_end_time_of_day = 235959,
    @active_start_date = 0,
    @active_end_date = 0,
    @job_login = NULL,
    @job_password = NULL,
    @publisher_security_mode = 1;
GO

PRINT '';
PRINT '=== Publisher Setup Completed Successfully! ===';
PRINT '';
PRINT 'Publisher Server: ' + @@SERVERNAME;
PRINT 'Publication: EmployeePublication';
PRINT 'Database: PublisherDB';
PRINT 'Table: Employees';
PRINT '';
GO

USE PublisherDB;
GO

SELECT * FROM "Employees";    
GO