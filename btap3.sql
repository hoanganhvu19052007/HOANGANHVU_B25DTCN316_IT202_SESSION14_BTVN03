USE RikkeiClinicDB;

DELIMITER //

CREATE PROCEDURE Dispense_Medicine (
    IN  p_patient_id INT,
    IN  p_medicine_id INT,
    IN  p_qty INT,
    OUT p_status_message VARCHAR(100)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_amount DECIMAL(18,2);

    -- Bắt đầu transaction
    START TRANSACTION;

    -- 1. Lấy tồn kho & đơn giá thuốc
    SELECT stock, price
    INTO v_stock, v_price
    FROM Medicines
    WHERE medicine_id = p_medicine_id
    FOR UPDATE;

    -- Nếu không tìm thấy thuốc
    IF v_stock IS NULL THEN
        SET p_status_message = 'Lỗi: Không tìm thấy thuốc';
        ROLLBACK;
        LEAVE proc_end;
    END IF;

    -- 2. Kiểm tra tồn kho đủ hay không
    IF v_stock < p_qty THEN
        SET p_status_message = 'Lỗi: Số lượng tồn kho không đủ';
        ROLLBACK;
        LEAVE proc_end;
    END IF;

    -- 3. Tính tiền
    SET v_amount = v_price * p_qty;

    -- 4. Cập nhật kho thuốc
    UPDATE Medicines
    SET stock = stock - p_qty
    WHERE medicine_id = p_medicine_id;

    -- 5. Cập nhật công nợ bệnh nhân
    -- Nếu đã có dòng công nợ
    IF EXISTS (SELECT 1 FROM Patient_Invoices WHERE patient_id = p_patient_id) THEN
        UPDATE Patient_Invoices
        SET total_due = total_due + v_amount,
            last_updated = NOW()
        WHERE patient_id = p_patient_id;
    ELSE
        INSERT INTO Patient_Invoices (patient_id, total_due, last_updated)
        VALUES (p_patient_id, v_amount, NOW());
    END IF;

    -- 6. Commit
    COMMIT;
    SET p_status_message = 'Đã cấp phát thành công';

    -- Nhãn kết thúc
    proc_end: BEGIN END;

END //

DELIMITER ;
