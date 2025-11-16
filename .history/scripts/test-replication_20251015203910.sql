USE PublisherDB;
GO

PRINT '=== Testing Replication ===';
PRINT '';

-- Insert dữ liệu mới
PRINT 'Inserting new employee record...';
INSERT INTO Employees (FirstName, LastName, Email, Department, Salary)
VALUES ('Test', 'User', 'test.user@example.com', 'QA', 60000);
GO

-- Update dữ liệu
PRINT 'Updating employee record...';
UPDATE Employees 
SET Salary = Salary * 1.1, ModifiedDate = GETDATE()
WHERE EmployeeID = 1;
GO

-- Hiển thị dữ liệu Publisher
PRINT '';
PRINT '=== Publisher Data ===';
SELECT * FROM Employees ORDER BY EmployeeID;
GO

PRINT '';
PRINT 'Wait 10-15 seconds then check Subscriber databases...';
PRINT '';
PRINT 'Run on Subscriber1:';
PRINT 'USE SubscriberDB1; SELECT * FROM Employees;';
PRINT '';
PRINT 'Run on Subscriber2:';
PRINT 'USE SubscriberDB2; SELECT * FROM Employees;';
GO