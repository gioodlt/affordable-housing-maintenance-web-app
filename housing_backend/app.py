from flask import Flask, request, jsonify
from flask_cors import CORS
from psycopg2 import Error, IntegrityError
from psycopg2.extras import RealDictCursor
from db import get_connection

app = Flask(__name__)
CORS(app)

VALID_PRIORITIES = ("LOW", "MEDIUM", "HIGH")
VALID_STATUSES = ("OPEN", "IN_PROGRESS", "COMPLETED", "CANCELLED")


@app.route("/", methods=["GET"])
def home():
    return jsonify({"message": "Housing Maintenance API is running"})


@app.route("/api/work-orders", methods=["GET"])
def get_work_orders():
    status = request.args.get("status")
    priority = request.args.get("priority")
    property_id = request.args.get("property_id")
    category_id = request.args.get("category_id")

    query = """
        SELECT
            wo.work_order_id,
            p.property_name,
            u.unit_number,
            ic.category_name AS issue_category,
            wo.description,
            wo.priority,
            wo.status,
            wo.submitted_at,
            wo.completed_at,
            STRING_AGG(DISTINCT t.technician_code, ', ')
                AS technician_code
        FROM work_order wo
        JOIN unit u ON wo.unit_id = u.unit_id
        JOIN property p ON u.property_id = p.property_id
        JOIN issue_category ic ON wo.category_id = ic.category_id
        LEFT JOIN work_assignment wa
            ON wo.work_order_id = wa.work_order_id
        LEFT JOIN technician t
            ON wa.technician_id = t.technician_id
        WHERE 1 = 1
    """

    params = []

    if status:
        if status not in VALID_STATUSES:
            return jsonify({"error": "Invalid status"}), 400
        query += " AND wo.status = %s"
        params.append(status)

    if priority:
        if priority not in VALID_PRIORITIES:
            return jsonify({"error": "Invalid priority"}), 400
        query += " AND wo.priority = %s"
        params.append(priority)

    if property_id:
        if not property_id.isdigit():
            return jsonify({"error": "Invalid property ID"}), 400
        query += " AND p.property_id = %s"
        params.append(int(property_id))

    if category_id:
        if not category_id.isdigit():
            return jsonify({"error": "Invalid category ID"}), 400
        query += " AND wo.category_id = %s"
        params.append(int(category_id))

    query += """
        GROUP BY wo.work_order_id, p.property_name,
                 u.unit_number, ic.category_name
        ORDER BY wo.submitted_at DESC
    """

    conn = None

    try:
        conn = get_connection()

        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(query, params)
            results = cur.fetchall()

        return jsonify(results)

    except Error:
        return jsonify({"error": "Unable to retrieve work orders"}), 500

    finally:
        if conn is not None:
            conn.close()


@app.route("/api/work-orders", methods=["POST"])
def create_work_order():
    data = request.get_json(silent=True)

    if not isinstance(data, dict):
        return jsonify({"error": "Invalid JSON request"}), 400

    required_fields = [
        "unit_id",
        "resident_code_id",
        "category_id",
        "description",
        "priority"
    ]

    for field in required_fields:
        if field not in data or data[field] is None:
            return jsonify({"error": f"Missing field: {field}"}), 400

    description = data["description"]
    priority = data["priority"]

    if not isinstance(description, str) or not description.strip():
        return jsonify({"error": "Description cannot be empty"}), 400

    if priority not in VALID_PRIORITIES:
        return jsonify({"error": "Invalid priority"}), 400

    for field in ("unit_id", "resident_code_id", "category_id"):
        if type(data[field]) is not int or data[field] <= 0:
            return jsonify({"error": f"Invalid {field}"}), 400

    conn = None

    try:
        conn = get_connection()

        with conn.cursor() as cur:
            cur.execute("""
                INSERT INTO work_order (
                    unit_id,
                    resident_code_id,
                    category_id,
                    description,
                    priority,
                    status
                )
                VALUES (%s, %s, %s, %s, %s, 'OPEN')
                RETURNING work_order_id
            """, (
                data["unit_id"],
                data["resident_code_id"],
                data["category_id"],
                description.strip(),
                priority
            ))

            work_order_id = cur.fetchone()[0]

            cur.execute("""
                INSERT INTO work_status_history (
                    work_order_id,
                    status
                )
                VALUES (%s, 'OPEN')
            """, (work_order_id,))

        conn.commit()

        return jsonify({
            "message": "Work order created successfully",
            "work_order_id": work_order_id,
            "status": "OPEN"
        }), 201

    except IntegrityError:
        if conn is not None:
            conn.rollback()

        return jsonify({
            "error": "Invalid reference or database constraint violation"
        }), 400

    except Error:
        if conn is not None:
            conn.rollback()

        return jsonify({"error": "Unable to create work order"}), 500

    finally:
        if conn is not None:
            conn.close()


@app.route("/api/lookups", methods=["GET"])
def get_lookups():
    conn = None

    try:
        conn = get_connection()

        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT property_id, property_name
                FROM property
                ORDER BY property_name
            """)
            properties = cur.fetchall()

            cur.execute("""
                SELECT u.unit_id, u.unit_number,
                       u.property_id, p.property_name
                FROM unit u
                JOIN property p ON u.property_id = p.property_id
                ORDER BY p.property_name, u.unit_number
            """)
            units = cur.fetchall()

            cur.execute("""
                SELECT resident_code_id, resident_code
                FROM resident_code
                ORDER BY resident_code
            """)
            residents = cur.fetchall()

            cur.execute("""
                SELECT category_id, category_name
                FROM issue_category
                ORDER BY category_name
            """)
            categories = cur.fetchall()

        return jsonify({
            "properties": properties,
            "units": units,
            "residents": residents,
            "categories": categories,
            "priorities": VALID_PRIORITIES,
            "statuses": VALID_STATUSES
        })

    except Error:
        return jsonify({"error": "Unable to retrieve lookup data"}), 500

    finally:
        if conn is not None:
            conn.close()


if __name__ == "__main__":
    app.run(port=5000)