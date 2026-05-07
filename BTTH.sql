CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;
/*
PHÂN TÍCH I/O
1. INPUT
- p_patient_id: mã bệnh nhân
- p_medicine_id: mã thuốc
- p_quantity: số lượng thuốc kê
- p_discount_code: mã giảm giá
 Đây là dữ liệu truyền vào hệ thống nên dùng IN.
2. OUTPUT
- p_message : thông báo trạng thái Dùng OUT vì Procedure cần trả kết quả cho Frontend.
3. BIẾN CỤC BỘ
- v_stock : lưu tồn kho hiện tại
- v_price : lưu đơn giá thuốc
- v_total : lưu thành tiền gốc
- v_final_amount : lưu số tiền sau giảm giá
Các biến này chỉ dùng tạm bên trong Procedure nên dùng DECLARE.
*/
CREATE TABLE Medicines (
    medicine_id INT PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(18,2),
    stock INT
);

CREATE TABLE Patient_Invoices (
    patient_id INT PRIMARY KEY,
    total_due DECIMAL(18,2) DEFAULT 0
);
INSERT INTO Medicines VALUES
(1, 'Amoxicillin 500mg', 15000, 100),
(2, 'Panadol Extra', 5000, 5);
INSERT INTO Patient_Invoices VALUES
(1, 1500000),
(2, 0),
(3, 0);
DROP PROCEDURE IF EXISTS ProcessPrescription;
DELIMITER //
CREATE PROCEDURE ProcessPrescription(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    IN p_discount_code VARCHAR(50),
    OUT p_message VARCHAR(255)
)
BEGIN
    -- biến lưu tồn kho hiện tại
    DECLARE v_stock INT;
    -- biến lưu giá thuốc
    DECLARE v_price DECIMAL(18,2);
    -- biến lưu tổng tiền ban đầu
    DECLARE v_total DECIMAL(18,2);
    -- biến lưu tiền sau giảm giá
    DECLARE v_final_amount DECIMAL(18,2);
    -- Lấy tồn kho và giá thuốc từ bảng Medicines
    -- INTO dùng để đưa dữ liệu SELECT được vào biến
    SELECT stock, price
    INTO v_stock, v_price
    FROM Medicines
    WHERE medicine_id = p_medicine_id;
    -- Kiểm tra dữ liệu đầu vào.
    -- Nếu số lượng <= 0 dữ liệu không hợp lệ
    IF p_quantity <= 0 THEN
        SET p_message = 'That bai: So luong khong hop le';
    -- Kiểm tra tồn kho.
    -- Nếu số lượng kê lớn hơn số lượng còn trong kho không được trừ kho không được tính tiền
    ELSEIF p_quantity > v_stock THEN
        SET p_message = 'That bai: Kho khong du thuoc';
    ELSE
        -- Trừ tồn kho
        -- stock = stock - p_quantity
        UPDATE Medicines
        SET stock = stock - p_quantity
        WHERE medicine_id = p_medicine_id;
        -- Tính tiền gốc
        SET v_total = p_quantity * v_price;
        -- Kiểm tra mã giảm giá
        -- Nếu mã = NV-RIKKEI giảm 50%
        -- Nếu sai mã hoặc NULL giữ nguyên giá gốc
        IF p_discount_code = 'NV-RIKKEI' THEN
            SET v_final_amount = v_total * 0.5;
        ELSE
            SET v_final_amount = v_total;
        END IF;
        -- Cộng tiền vào công nợ bệnh nhân.
        -- total_due = total_due cũ + tiền mới
        UPDATE Patient_Invoices
        SET total_due = total_due + v_final_amount
        WHERE patient_id = p_patient_id;
        -- Trả thông báo thành công cho hệ thống
        SET p_message = 'Thanh cong: Da xu ly don thuoc';
    END IF;
END //
DELIMITER ;
-- Kê đơn bình thường không có mã giảm giá
CALL ProcessPrescription(1,1,2,NULL,@msg1);
SELECT @msg1;
-- kiểm tra lại tồn kho
SELECT * FROM Medicines;
-- kiểm tra công nợ
SELECT * FROM Patient_Invoices;
-- Có mã giảm giá NV-RIKKEI giảm 50%
CALL ProcessPrescription(2,1,4,'NV-RIKKEI',@msg2);
SELECT @msg2;
SELECT * FROM Medicines;
SELECT * FROM Patient_Invoices;
-- Kê quá số lượng tồn kho
-- Kho Panadol chỉ còn 5
-- nhưng kê 10
CALL ProcessPrescription(3,2,10,NULL,@msg3);
SELECT @msg3;
SELECT * FROM Medicines;
SELECT * FROM Patient_Invoices;
-- Nhập số lượng âm
CALL ProcessPrescription(1,1,-5,NULL,@msg4);
SELECT @msg4;
SELECT * FROM Medicines;