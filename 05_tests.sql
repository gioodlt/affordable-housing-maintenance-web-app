

-- CSE 5720 Project 2
-- Group 5: Affordable Housing Maintenance Work Orders
-- File: 05_tests.sql



-- TEST 1  -  verify row counts for all eight tables
SELECT 'PROPERTY' AS table_name, COUNT(*) AS row_count FROM PROPERTY
UNION ALL SELECT 'UNIT', COUNT(*) FROM UNIT
UNION ALL SELECT 'RESIDENT_CODE', COUNT(*) FROM RESIDENT_CODE
UNION ALL SELECT 'ISSUE_CATEGORY', COUNT(*) FROM ISSUE_CATEGORY
UNION ALL SELECT 'TECHNICIAN', COUNT(*) FROM TECHNICIAN
UNION ALL SELECT 'WORK_ORDER', COUNT(*) FROM WORK_ORDER
UNION ALL SELECT 'WORK_ASSIGNMENT', COUNT(*) FROM WORK_ASSIGNMENT
UNION ALL SELECT 'WORK_STATUS_HISTORY', COUNT(*) FROM WORK_STATUS_HISTORY
ORDER BY table_name;




-- TEST 2  -  duplicate unit number in the same property must be rejected
BEGIN;

DO $$
DECLARE
    v_property_id INTEGER;
    v_unit_number VARCHAR(20);
    v_unit_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT property_id, unit_number
    INTO v_property_id, v_unit_number
    FROM UNIT
    ORDER BY unit_id
    LIMIT 1;

    IF v_property_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 2 skipped; UNIT has no rows.';
    ELSE
        SELECT COALESCE(MAX(unit_id), 0) + 100000
        INTO v_unit_id
        FROM UNIT;

        BEGIN
            INSERT INTO UNIT (unit_id, property_id, unit_number)
            VALUES (v_unit_id, v_property_id, v_unit_number);
        EXCEPTION WHEN unique_violation THEN
            v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: duplicate unit number was rejected.';
        ELSE
            RAISE WARNING 'FAIL: duplicate unit number was accepted; check UNIQUE(property_id, unit_number).';
        END IF;
    END IF;
END $$;

ROLLBACK;




-- TEST 3  -  invalid priority must be rejected by a CHECK constraint
BEGIN;

DO $$
DECLARE
    v_unit_id INTEGER;
    v_resident_id INTEGER;
    v_category_id INTEGER;
    v_work_order_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT unit_id INTO v_unit_id
    FROM UNIT ORDER BY unit_id LIMIT 1;

    SELECT resident_code_id INTO v_resident_id
    FROM RESIDENT_CODE ORDER BY resident_code_id LIMIT 1;

    SELECT category_id INTO v_category_id
    FROM ISSUE_CATEGORY ORDER BY category_id LIMIT 1;

    IF v_unit_id IS NULL OR v_resident_id IS NULL OR v_category_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 3 skipped; required parent-table data is missing.';
    ELSE
        SELECT COALESCE(MAX(work_order_id), 0) + 100000
        INTO v_work_order_id
        FROM WORK_ORDER;

        BEGIN
            INSERT INTO WORK_ORDER
                (work_order_id, unit_id, resident_code_id, category_id,
                 description, priority, status, submitted_at, completed_at)
            VALUES
                (v_work_order_id, v_unit_id, v_resident_id, v_category_id,
                 'Verification test: invalid priority', 'URGENT', 'OPEN',
                 CURRENT_TIMESTAMP, NULL);
        EXCEPTION WHEN check_violation THEN
            v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: invalid priority was rejected.';
        ELSE
            RAISE WARNING 'FAIL: invalid priority was accepted; check priority CHECK constraint.';
        END IF;
    END IF;
END $$;

ROLLBACK;




-- TEST 4  -  invalid status must be rejected by a CHECK constraint
BEGIN;

DO $$
DECLARE
    v_unit_id INTEGER;
    v_resident_id INTEGER;
    v_category_id INTEGER;
    v_work_order_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT unit_id INTO v_unit_id
    FROM UNIT ORDER BY unit_id LIMIT 1;

    SELECT resident_code_id INTO v_resident_id
    FROM RESIDENT_CODE ORDER BY resident_code_id LIMIT 1;

    SELECT category_id INTO v_category_id
    FROM ISSUE_CATEGORY ORDER BY category_id LIMIT 1;

    IF v_unit_id IS NULL OR v_resident_id IS NULL OR v_category_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 4 skipped; required parent-table data is missing.';
    ELSE
        SELECT COALESCE(MAX(work_order_id), 0) + 100001
        INTO v_work_order_id
        FROM WORK_ORDER;

        BEGIN
            INSERT INTO WORK_ORDER
                (work_order_id, unit_id, resident_code_id, category_id,
                 description, priority, status, submitted_at, completed_at)
            VALUES
                (v_work_order_id, v_unit_id, v_resident_id, v_category_id,
                 'Verification test: invalid status', 'LOW', 'WAITING',
                 CURRENT_TIMESTAMP, NULL);
        EXCEPTION WHEN check_violation THEN
            v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: invalid status was rejected.';
        ELSE
            RAISE WARNING 'FAIL: invalid status was accepted; check status CHECK constraint.';
        END IF;
    END IF;
END $$;

ROLLBACK;




-- TEST 5  -  completed_at earlier than submitted_at must be rejected.
BEGIN;

DO $$
DECLARE
    v_unit_id INTEGER;
    v_resident_id INTEGER;
    v_category_id INTEGER;
    v_work_order_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT unit_id INTO v_unit_id
    FROM UNIT ORDER BY unit_id LIMIT 1;

    SELECT resident_code_id INTO v_resident_id
    FROM RESIDENT_CODE ORDER BY resident_code_id LIMIT 1;

    SELECT category_id INTO v_category_id
    FROM ISSUE_CATEGORY ORDER BY category_id LIMIT 1;

    IF v_unit_id IS NULL OR v_resident_id IS NULL OR v_category_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 5 skipped; required parent-table data is missing.';
    ELSE
        SELECT COALESCE(MAX(work_order_id), 0) + 100002
        INTO v_work_order_id
        FROM WORK_ORDER;

        BEGIN
            INSERT INTO WORK_ORDER
                (work_order_id, unit_id, resident_code_id, category_id,
                 description, priority, status, submitted_at, completed_at)
            VALUES
                (v_work_order_id, v_unit_id, v_resident_id, v_category_id,
                 'Verification test: invalid completion time', 'MEDIUM', 'COMPLETED',
                 TIMESTAMP '2026-01-02 12:00:00',
                 TIMESTAMP '2026-01-01 12:00:00');
        EXCEPTION WHEN check_violation THEN
            v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: earlier completion timestamp was rejected.';
        ELSE
            RAISE WARNING 'FAIL: earlier completion timestamp was accepted; check timestamp CHECK constraint.';
        END IF;
    END IF;
END $$;

ROLLBACK;




-- TEST 6  -  a work order with a nonexistent unit_id must be rejected.
BEGIN;

DO $$
DECLARE
    v_resident_id INTEGER;
    v_category_id INTEGER;
    v_work_order_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT resident_code_id INTO v_resident_id
    FROM RESIDENT_CODE ORDER BY resident_code_id LIMIT 1;

    SELECT category_id INTO v_category_id
    FROM ISSUE_CATEGORY ORDER BY category_id LIMIT 1;

    IF v_resident_id IS NULL OR v_category_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 6 skipped; RESIDENT_CODE or ISSUE_CATEGORY has no rows.';
    ELSE
        SELECT COALESCE(MAX(work_order_id), 0) + 100003
        INTO v_work_order_id
        FROM WORK_ORDER;

        BEGIN
            INSERT INTO WORK_ORDER
                (work_order_id, unit_id, resident_code_id, category_id,
                 description, priority, status, submitted_at, completed_at)
            VALUES
                (v_work_order_id, -999999, v_resident_id, v_category_id,
                 'Verification test: invalid unit foreign key', 'LOW', 'OPEN',
                 CURRENT_TIMESTAMP, NULL);
        EXCEPTION WHEN foreign_key_violation THEN
            v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: nonexistent unit_id was rejected by the foreign key.';
        ELSE
            RAISE WARNING 'FAIL: nonexistent unit_id was accepted; check WORK_ORDER foreign key.';
        END IF;
    END IF;
END $$;

ROLLBACK;




-- TEST 7  -  work orders may be unassigned
SELECT 
	wo.work_order_id, 
	wo.status,
	wo.priority,
	wo.submitted_at
FROM WORK_ORDER AS wo
LEFT JOIN WORK_ASSIGNMENT AS wa
    ON wo.work_order_id = wa.work_order_id
WHERE wa.assignment_id IS NULL
ORDER BY wo.submitted_at;





-- TEST 8A  -  a COMPLETED work order without completed_at should be rejected
BEGIN;

DO $$

DECLARE
    v_unit_id INTEGER;
    v_resident_id INTEGER;
    v_category_id INTEGER;
    v_work_order_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT unit_id INTO v_unit_id
    FROM UNIT ORDER BY unit_id LIMIT 1;

    SELECT resident_code_id INTO v_resident_id
    FROM RESIDENT_CODE ORDER BY resident_code_id LIMIT 1;

    SELECT category_id INTO v_category_id
    FROM ISSUE_CATEGORY ORDER BY category_id LIMIT 1;

    SELECT COALESCE(MAX(work_order_id), 0) + 100004
    INTO v_work_order_id
    FROM WORK_ORDER;

    IF v_unit_id IS NULL OR v_resident_id IS NULL OR v_category_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 8A skipped; required parent-table data is missing';
    ELSE
        BEGIN
            INSERT INTO WORK_ORDER(
                work_order_id, unit_id, resident_code_id, category_id,
                description, priority, status, submitted_at, completed_at )
            VALUES(
                v_work_order_id, v_unit_id, v_resident_id, v_category_id,
                'Verification test: completed without timestamp',
                'LOW', 'COMPLETED', CURRENT_TIMESTAMP, NULL );
        EXCEPTION WHEN check_violation THEN v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: COMPLETED work order without completed_at was rejected';
        ELSE
            RAISE WARNING 'FAIL: COMPLETED work order without completed_at was accepted';
        END IF;
    END IF;
    
END $$;

ROLLBACK;


-- TEST 8B  -  a non-COMPLETED work order with completed_at must be rejected
BEGIN;

DO $$

DECLARE
    v_unit_id INTEGER;
    v_resident_id INTEGER;
    v_category_id INTEGER;
    v_work_order_id INTEGER;
    v_rejected BOOLEAN := FALSE;
BEGIN
    SELECT unit_id INTO v_unit_id
    FROM UNIT ORDER BY unit_id LIMIT 1;

    SELECT resident_code_id INTO v_resident_id
    FROM RESIDENT_CODE ORDER BY resident_code_id LIMIT 1;

    SELECT category_id INTO v_category_id
    FROM ISSUE_CATEGORY ORDER BY category_id LIMIT 1;

    SELECT COALESCE(MAX(work_order_id), 0) + 100005
    INTO v_work_order_id
    FROM WORK_ORDER;

    IF v_unit_id IS NULL OR v_resident_id IS NULL OR v_category_id IS NULL THEN
        RAISE WARNING 'FAIL: TEST 8B skipped; required parent-table data is missing';
    ELSE
        BEGIN
            INSERT INTO WORK_ORDER(
                work_order_id, unit_id, resident_code_id, category_id,
                description, priority, status, submitted_at, completed_at )
            VALUES(
                v_work_order_id, v_unit_id, v_resident_id, v_category_id,
                'Verification test: open with completion timestamp',
                'LOW', 'OPEN', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP );
        EXCEPTION WHEN check_violation THEN v_rejected := TRUE;
        END;

        IF v_rejected THEN
            RAISE NOTICE 'PASS: non-COMPLETED work order with completed_at was rejected';
        ELSE
            RAISE WARNING 'FAIL: non-COMPLETED work order with completed_at was accepted';
        END IF;
    END IF;
    
END $$;

ROLLBACK;





-- TEST 9: Check for status-history rows without a matching work order
-- Expected - 0 rows because the foreign key should prevent orphan rows
SELECT 
	h.history_id, 
	h.work_order_id, 
	h.status, 
	h.changed_at
FROM WORK_STATUS_HISTORY AS h
LEFT JOIN WORK_ORDER AS wo 
	ON h.work_order_id = wo.work_order_id
WHERE wo.work_order_id IS NULL;




-- TEST 10  -  summary counts for the report  -  work orders grouped by status
SELECT
    status,
    COUNT(*) AS work_order_count
FROM WORK_ORDER
GROUP BY status
ORDER BY status;

-- Work orders grouped by priority.
SELECT
    priority,
    COUNT(*) AS work_order_count
FROM WORK_ORDER
GROUP BY priority
ORDER BY priority;




-- TEST 11  -  checks whether latest status-history entry matches current WORK_ORDER.status
-- Expected - 0 rows
WITH latest_status AS(
	SELECT DISTINCT ON (work_order_id) 
		work_order_id,
		status,	
		changed_at
    FROM WORK_STATUS_HISTORY
    ORDER BY work_order_id, changed_at DESC, history_id DESC)
SELECT 
	wo.work_order_id, 
	wo.status AS current_status, 
	ls.status AS latest_history_status, 
	ls.changed_at
FROM WORK_ORDER AS wo
LEFT JOIN latest_status AS ls 
	ON wo.work_order_id = ls.work_order_id
WHERE ls.work_order_id IS NULL 
	OR wo.status <> ls.status
ORDER BY wo.work_order_id;














