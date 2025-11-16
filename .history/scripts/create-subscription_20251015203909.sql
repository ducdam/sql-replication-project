USE PublisherDB;
GO

-- Tạo push subscription cho Subscriber 1
EXEC sp_addsubscription 
    @publication = N'EmployeePublication',
    @subscriber = N'sql-subscriber1',
    @destination_db = N'SubscriberDB1',
    @subscription_type = N'Push',
    @sync_type = N'automatic',
    @article = N'all',
    @update_mode = N'read only',
    @subscriber_type = 0;
GO

EXEC sp_addpushsubscription_agent 
    @publication = N'EmployeePublication',
    @subscriber = N'sql-subscriber1',
    @subscriber_db = N'SubscriberDB1',
    @job_login = N'sa',
    @job_password = N'YourStrong@Passw0rd',
    @subscriber_security_mode = 0,
    @subscriber_login = N'sa',
    @subscriber_password = N'YourStrong@Passw0rd',
    @frequency_type = 64,
    @frequency_interval = 0,
    @frequency_relative_interval = 0,
    @frequency_recurrence_factor = 0,
    @frequency_subday = 0,
    @frequency_subday_interval = 0,
    @active_start_time_of_day = 0,
    @active_end_time_of_day = 235959,
    @active_start_date = 0,
    @active_end_date = 0,
    @dts_package_location = N'Distributor';
GO

-- Tạo push subscription cho Subscriber 2
EXEC sp_addsubscription 
    @publication = N'EmployeePublication',
    @subscriber = N'sql-subscriber2',
    @destination_db = N'SubscriberDB2',
    @subscription_type = N'Push',
    @sync_type = N'automatic',
    @article = N'all',
    @update_mode = N'read only',
    @subscriber_type = 0;
GO

EXEC sp_addpushsubscription_agent 
    @publication = N'EmployeePublication',
    @subscriber = N'sql-subscriber2',
    @subscriber_db = N'SubscriberDB2',
    @job_login = N'sa',
    @job_password = N'YourStrong@Passw0rd',
    @subscriber_security_mode = 0,
    @subscriber_login = N'sa',
    @subscriber_password = N'YourStrong@Passw0rd',
    @frequency_type = 64,
    @frequency_interval = 0,
    @frequency_relative_interval = 0,
    @frequency_recurrence_factor = 0,
    @frequency_subday = 0,
    @frequency_subday_interval = 0,
    @active_start_time_of_day = 0,
    @active_end_time_of_day = 235959,
    @active_start_date = 0,
    @active_end_date = 0,
    @dts_package_location = N'Distributor';
GO

PRINT 'Subscriptions created successfully!';
GO