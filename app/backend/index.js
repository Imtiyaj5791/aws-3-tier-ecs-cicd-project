const express = require("express");
const cors = require("cors");
require("dotenv").config();

const pool = require("./db");

const app = express();

app.use(cors());
app.use(express.json());

app.get("/api/health", (req, res) => {
  res.json({
    status: "healthy",
    message: "Backend is running"
  });
});


app.get("/api/products", async (req, res) => {
  try {
    const search = req.query.search;

    let result;

    if (search) {
      result = await pool.query(
        "SELECT * FROM products WHERE name ILIKE $1",
        [`%${search}%`]
      );
    } else {
      result = await pool.query("SELECT * FROM products");
    }

    res.json(result.rows);
  } catch (error) {
    console.error("Database error:", error);
    res.status(500).json({ error: "Failed to fetch products" });
  }
});


const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
  console.log(`Backend running on port ${PORT}`);
});