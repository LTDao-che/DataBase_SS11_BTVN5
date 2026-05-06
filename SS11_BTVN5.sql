DELIMITER //
CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id AND status = 'Available'
    LIMIT 1
    FOR UPDATE; 
END //
DELIMITER ;

DELIMITER //
CREATE PROCEDURE TransferPatientOneTouch(
    IN p_patient_id INT,
    IN p_dept_id INT,
    OUT p_assigned_bed_id INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_current_status VARCHAR(50);
    DECLARE v_new_bed_id INT;
    DECLARE v_old_bed_id INT;
    DECLARE v_dept_name VARCHAR(100);

    START TRANSACTION;

    SELECT status, current_bed_id INTO v_current_status, v_old_bed_id
    FROM Patients WHERE patient_id = p_patient_id;

    IF v_current_status = 'Completed' THEN
        SET p_status_message = 'Error: Patient already discharged.';
        SET p_assigned_bed_id = NULL;
        ROLLBACK;    
    ELSEIF (SELECT COUNT(*) FROM Departments WHERE dept_id = p_dept_id) = 0 THEN
        SET p_status_message = 'Error: Department ID does not exist.';
        ROLLBACK;
    ELSE
        CALL FindAvailableBed(p_dept_id, v_new_bed_id);
        IF v_new_bed_id IS NULL THEN
            SELECT dept_name INTO v_dept_name FROM Departments WHERE dept_id = p_dept_id;
            SET p_status_message = CONCAT('Refused: Department ', v_dept_name, ' is full.');
            ROLLBACK;
        ELSE
            UPDATE Beds SET status = 'Available' WHERE bed_id = v_old_bed_id;
            UPDATE Beds SET status = 'Occupied' WHERE bed_id = v_new_bed_id;
			UPDATE Patients 
            SET current_bed_id = v_new_bed_id, dept_id = p_dept_id 
            WHERE patient_id = p_patient_id;
            SET p_assigned_bed_id = v_new_bed_id;
            SET p_status_message = 'Success: Patient transferred successfully.';
            COMMIT;
        END IF;
    END IF;
END //
DELIMITER ;