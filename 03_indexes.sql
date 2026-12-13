

-- CSE 5720 Project 2
-- Group 5: Affordable Housing Maintenance Work Orders
-- File: 03_indexes.sql


-- Two additional B-tree indexes other than those automatically create by PKs and UNIQUE constraints





-- 1. supports work-order filtering by status & priority, followed by range filtering via submitted_at
CREATE INDEX idx_work_order_status_priority_submitted
ON WORK_ORDER USING BTREE(status, priority, submitted_at);



-- 2. supports technician based searches as well as technician assignment queries
CREATE INDEX idx_work_assignment_technician_work_order
ON WORK_ASSIGNMENT USING BTREE(technician_id, work_order_id);





