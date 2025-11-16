# Hướng dẫn chi tiết về lỗi và cách khắc phục

## Vấn đề hiện tại

Lỗi "The Distributor has not been installed correctly" xảy ra vì:

1. **Publisher container** cần kết nối với **Distributor container** qua mạng Docker
2. Trong script hiện tại, chúng ta dùng `@@SERVERNAME` (ví dụ: `46752d380644`) để tham chiếu distributor
3. Tên `@@SERVERNAME` này KHÔNG thể resolve được từ publisher container sang distributor container

## Giải pháp

Có 2 cách giải quyết:

### Cách 1: Đổi tên server nội bộ thành hostname (Khuyến nghị)

Thay đổi `@@SERVERNAME` của mỗi container thành hostname của chúng:
- Publisher: `sql-publisher`
- Distributor: `sql-distributor`
- Subscriber: `sql-subscriber`

**Bước thực hiện:**

```bash
# 1. Trên DISTRIBUTOR
docker exec -i sql-distributor /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C -Q "
DECLARE @old sysname = @@SERVERNAME;
IF @old IS NOT NULL AND @old <> 'sql-distributor'
BEGIN
    EXEC sp_dropserver @server = @old, @droplogins = 'droplogins';
END
EXEC sp_addserver @server = N'sql-distributor', @local = 'local';
"

# 2. Trên PUBLISHER  
docker exec -i sql-publisher /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C -Q "
DECLARE @old sysname = @@SERVERNAME;
IF @old IS NOT NULL AND @old <> 'sql-publisher'
BEGIN
    EXEC sp_dropserver @server = @old, @droplogins = 'droplogins';
END
EXEC sp_addserver @server = N'sql-publisher', @local = 'local';
"

# 3. Trên SUBSCRIBER
docker exec -i sql-subscriber /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C -Q "
DECLARE @old sysname = @@SERVERNAME;
IF @old IS NOT NULL AND @old <> 'sql-subscriber'
BEGIN
    EXEC sp_dropserver @server = @old, @droplogins = 'droplogins';
END
EXEC sp_addserver @server = N'sql-subscriber', @local = 'local';
"

# 4. KHỞI ĐỘNG LẠI TẤT CẢ (BẮT BUỘC)
docker-compose restart

# 5. Đợi SQL Server khởi động (30 giây)
sleep 30

# 6. Kiểm tra @@SERVERNAME mới
docker exec -i sql-distributor /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C -Q "SELECT @@SERVERNAME"
docker exec -i sql-publisher /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C -Q "SELECT @@SERVERNAME"
docker exec -i sql-subscriber /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C -Q "SELECT @@SERVERNAME"
```

**Sau khi đổi tên xong**, chỉnh lại các script:
- `setup-distributor.sql`: `@publisher = N'sql-publisher'` (dòng 72)
- `setup-publisher.sql`: `@remote_distributor = N'sql-distributor'` (dòng 31) và `@subscriber = N'sql-subscriber'` (dòng 68)

### Cách 2: Sử dụng Linked Server (Phức tạp hơn)

Tạo linked server giữa publisher và distributor, nhưng cách này phức tạp và ít được khuyến nghị.

## Sau khi áp dụng Cách 1

Chạy lại các script theo thứ tự:

```bash
# Dọn sạch (nếu cần)
docker exec -i sql-distributor /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C < scripts/drop.sql
docker exec -i sql-publisher /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C < scripts/drop.sql

# Cấu hình lại
docker exec -i sql-distributor /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C < scripts/setup-distributor.sql
docker exec -i sql-subscriber /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C < scripts/setup-subscriber.sql
docker exec -i sql-publisher /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '123456aA@' -C < scripts/setup-publisher.sql
```

## Tại sao cần phải như vậy?

SQL Server Replication yêu cầu:
1. Publisher phải có thể **kết nối** đến Distributor bằng tên server
2. Distributor phải có thể **kết nối** đến Publisher và Subscriber bằng tên server
3. Trong môi trường Docker, tên server phải là hostname có thể resolve được qua Docker network

Khi dùng `@@SERVERNAME` mặc định (ID container ngẫu nhiên), các container không thể tìm thấy nhau qua mạng Docker → lỗi kết nối.

Giải pháp: Đặt `@@SERVERNAME` = hostname của container để các container có thể tìm thấy nhau.
