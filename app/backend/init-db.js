const { Pool } = require("pg");

const pool = new Pool({
  host: process.env.DB_HOST,
  port: 5432,
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  ssl: { rejectUnauthorized: false }
});

async function initializeDatabase() {
  try {
    console.log("Connecting to database...");

    await pool.query(`
      CREATE TABLE IF NOT EXISTS products (
        id SERIAL PRIMARY KEY,
        name VARCHAR(100) NOT NULL,
        price NUMERIC(10,2) NOT NULL
      )
    `);

    console.log("Products table created/verified");

    const result = await pool.query("SELECT COUNT(*) FROM products");

    if (Number(result.rows[0].count) === 0) {
      await pool.query(`
        INSERT INTO products (name, price)
        VALUES
          ('Laptop', 75000),
          ('Headphones', 2500),
          ('Keyboard', 1500)
      `);
    }

    console.log("Database initialization successful");
  } catch (error) {
    console.error("DATABASE INITIALIZATION ERROR:", error);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
}

initializeDatabase();