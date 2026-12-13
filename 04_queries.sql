

-- CSE 5720 Project 2
-- Group 5: Affordable Housing Maintenance Work Orders
-- File: 04_queries.sql




-- Q1. search work orders using filters
-- Parameters:
-- $1 = status  -  (or NULL for all statuses) VARCHAR
-- $2 = priority  -  (or NULL for all priorities) VARCHAR
-- $3 = property_id  -  (or NULL for all properties) INTEGER
-- $4 = category_id  -  (or NULL for all categories) INTEGER
-- STRING_AGG keeps one result row per work order even if multiple technicians are assigned
SELECT wo.work_order_id, p.property_name, p.property_id, u.unit_number, 
	   ic.category_name AS issue_category, wo.priority, wo.status, wo.submitted_at, wo.completed_at, 
	   STRING_AGG(t.technician_code, ',' ORDER BY t.technician_code) AS assigned_technicians 
FROM WORK_ORDER AS wo 
JOIN UNIT AS u 
	ON wo.unit_id = u.unit_id 
JOIN PROPERTY AS p 
	ON u.property_id = p.property_id 
JOIN ISSUE_CATEGORY AS ic 
	ON wo.category_id = ic.category_id 
LEFT JOIN WORK_ASSIGNMENT AS wa 
	ON wo.work_order_id = wa.work_order_id 
LEFT JOIN TECHNICIAN AS t 
	ON wa.technician_id = t.technician_id 
WHERE ($1::VARCHAR IS NULL OR wo.status = $1::VARCHAR) AND 
	  ($2::VARCHAR IS NULL OR wo.priority = $2::VARCHAR) AND 
	  ($3::INTEGER IS NULL OR p.property_id = $3::INTEGER) AND 
	  ($4::INTEGER IS NULL OR wo.category_id = $4::INTEGER) 
	GROUP BY wo.work_order_id, p.property_name, p.property_id, 
			  u.unit_number, ic.category_name, wo.priority, 
			 wo.status, wo.submitted_at, wo.completed_at 
	ORDER BY wo.submitted_at DESC;




-- Q2. count work orders by property and issue category
SELECT p.property_name, 
	  ic.category_name AS issue_category, 
	  COUNT(wo.work_order_id) AS work_order_count
FROM WORK_ORDER AS wo
JOIN UNIT AS u 
	ON wo.unit_id = u.unit_id
JOIN PROPERTY AS p 
	ON u.property_id = p.property_id
JOIN ISSUE_CATEGORY AS ic 
	ON wo.category_id = ic.category_id
GROUP BY p.property_id, 
		 p.property_name,
		ic.category_id, 
		ic.category_name
ORDER BY p.property_name, ic.category_name;




-- Q3. show technicians assigned at least four OPEN work orders
SELECT t.technician_id, 
	   t.technician_code, 
	   COUNT(DISTINCT wo.work_order_id) AS open_work_order_count
FROM TECHNICIAN AS t
JOIN WORK_ASSIGNMENT AS wa 
	ON t.technician_id = wa.technician_id
JOIN WORK_ORDER AS wo 
	ON wa.work_order_id = wo.work_order_id
WHERE wo.status = 'OPEN'
GROUP BY t.technician_id, t.technician_code
HAVING COUNT(DISTINCT wo.work_order_id) >= 4
ORDER BY open_work_order_count DESC, t.technician_code;




-- Q4. find units with more work orders than the average unit  -  CTE includes every unit, including units with zero work orders
WITH unit_work_order_counts AS(
	SELECT u.unit_id, 
		   p.property_name, 
		   u.unit_number, 
		   COUNT(wo.work_order_id) AS work_order_count
	FROM UNIT AS u
    JOIN PROPERTY AS p 
    	ON u.property_id = p.property_id
    LEFT JOIN WORK_ORDER AS wo 
    	ON u.unit_id = wo.unit_id
    GROUP BY u.unit_id, p.property_name, u.unit_number )
SELECT 
	unit_id, 
	property_name, 
	unit_number, 
	work_order_count
FROM unit_work_order_counts
WHERE work_order_count > (
		SELECT AVG(work_order_count::NUMERIC) 
		FROM unit_work_order_counts)
ORDER BY 
	work_order_count DESC, 
	property_name, 
	unit_number;




-- Q5. list OPEN HIGH priority work orders older than seven days
SELECT
    wo.work_order_id,
    p.property_name,
    u.unit_number,
    wo.priority,
    wo.status,
    wo.submitted_at,
    CURRENT_TIMESTAMP - wo.submitted_at AS time_since_submission
FROM WORK_ORDER AS wo
JOIN UNIT AS u
    ON wo.unit_id = u.unit_id
JOIN PROPERTY AS p
    ON u.property_id = p.property_id
WHERE wo.status = 'OPEN' AND 
	  wo.priority = 'HIGH' AND 
	  wo.submitted_at < CURRENT_TIMESTAMP - INTERVAL '7 days'
ORDER BY wo.submitted_at ASC;




-- Q6. inserts a new work order and returns its ID
-- $1 = work_order_id
-- $2 = unit_id
-- $3 = resident_code_id
-- $4 = category_id
-- $5 = description
-- $6 = priority
INSERT INTO WORK_ORDER(
	work_order_id, 
	unit_id, 
	resident_code_id, 
	category_id, 
	description, 
	priority )
VALUES ($1, $2, $3, $4, $5, $6)
RETURNING work_order_id;














