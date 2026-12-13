# Database Systems Project 2
## Affordable Housing Maintenance Work-Order Web Application

Group 5: Giovanni De La Torre, Edgar Hernandez, Daniel Santoscoy, and Harshil Patel

## Project Overview

This project is a database-backed web application for managing affordable housing maintenance work orders. Users can search existing work orders, filter results, and submit new maintenance requests.

The application uses:

- PostgreSQL for the database
- Python and Flask for the backend API
- HTML, CSS, and JavaScript for the frontend

## Project Structure

```text
project2/
├── 01_schema.sql
├── 02_seed.sql
├── 03_indexes.sql
├── 04_queries.sql
├── 05_tests.sql
├── housing_backend/
├── housing_frontend/
├── README.md
└── Group5_final-report.pdf
```
## Database Setup

Create a PostgreSQL database named:

```text
affordable_housing_database
```

Run in this order:

```bash
psql -d affordable_housing_database -f 01_schema.sql
psql -d affordable_housing_database -f 02_seed.sql
psql -d affordable_housing_database -f 03_indexes.sql
```

Run the database tests with:

```bash
psql -d affordable_housing_database -f 05_tests.sql
```

## Backend Setup

Open a terminal inside the `housing_backend` folder:

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r requirements.txt
python3 app.py
```

The backend runs at:

```text
http://127.0.0.1:5000
```

The backend uses parameterized SQL statements, validates required input, handles database errors, and uses transactions when creating a work order and its initial status-history record.


Create a `.env` file inside the `housing_backend` folder:

```text
DB_HOST=localhost
DB_PORT=5432
DB_NAME=affordable_housing_database
DB_USER=your_postgresql_username
DB_PASSWORD=your_postgresql_password
```

## Frontend Setup

Open a second terminal inside the `housing_frontend/frontend` folder:

```bash
python3 -m http.server 5500
```

Open the application at:

```text
http://127.0.0.1:5500
```

The frontend includes two screens:

1. Work-order search and filtering
2. New work-order submission

## API Endpoints

### Get Work Orders

```text
GET /api/work-orders
```

This retrieves work orders and supports optional filters for status, priority, property, and issue category.

### Create a Work Order

```text
POST /api/work-orders
```

This validates and creates a new maintenance work order.

### Get Lookup Data

```text
GET /api/lookups
```

This retrieves properties, units, resident codes, issue categories, priorities, and statuses for the frontend.

## Application Workflow

1. The user opens the work-order search screen.
2. The frontend requests work orders from the Flask backend.
3. The backend retrieves records from PostgreSQL.
4. The user filters the results.
5. The user opens the new-work-order screen.
6. The backend validates and stores the new request.
7. The application displays the new work-order identifier.

## Team Contributions

- Giovanni De La Torre: Database design, normalization, functional dependencies, candidate keys, attribute closure, and report organization.
- Edgar Hernandez: SQL queries, B-tree indexes, EXPLAIN ANALYZE, and database testing.
- Daniel Santoscoy: Flask backend, PostgreSQL connection, API endpoints, validation, and transactions.
- Harshil Patel: Frontend search screen, new-work-order screen, and frontend testing.
