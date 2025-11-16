-- Tạo database Publisher
USE master;
GO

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
        ('Mike', 'Johnson', 'mike.johnson@example.com', 'Sales', 70000);
END
GO

-- Bật replication trên database
EXEC sp_replicationdboption 
    @dbname = N'PublisherDB',
    @optname = N'publish',
    @value = N'true';
GO

-- Tạo publication
EXEC sp_addpublication 
    @publication = N'EmployeePublication',
    @description = N'Publication for Employee data replication',
    @sync_method = N'concurrent',
    @retention = 0,
    @allow_push = N'true',
    @allow_pull = N'true',
    @allow_anonymous = N'false',
    @enabled_for_internet = N'false',
    @snapshot_in_defaultfolder = N'true',
    @compress_snapshot = N'false',
    @ftp_port = 21,
    @allow_subscription_copy = N'false',
    @add_to_active_directory = N'false',
    @repl_freq = N'continuous',
    @status = N'active',
    @independent_agent = N'true',
    @immediate_sync = N'false',
    @allow_sync_tran = N'false',
    @allow_queued_tran = N'false',
    @allow_dts = N'false',
    @replicate_ddl = 1;
GO

-- Thêm bảng vào publication
EXEC sp_addarticle 
    @publication = N'EmployeePublication',
    @article = N'Employees',
    @source_owner = N'dbo',
    @source_object = N'Employees',
    @type = N'logbased',
    @description = N'Employee table article',
    @creation_script = NULL,
    @pre_creation_cmd = N'drop',
    @schema_option = 0x000000000803509F,
    @identityrangemanagementoption = N'manual',
    @destination_table = N'Employees',
    @destination_owner = N'dbo',
    @vertical_partition = N'false',
    @ins_cmd = N'CALL sp_MSins_dboEmployees',
    @del_cmd = N'CALL sp_MSdel_dboEmployees',
    @upd_cmd = N'SCALL sp_MSupd_dboEmployees';
GO

PRINT 'Publisher setup completed successfully!';
GO