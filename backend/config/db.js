require("dotenv").config();
const mysql = require("mysql2/promise");

const pool = mysql.createPool({
  host:               process.env.DB_HOST     || "localhost",
  user:               process.env.DB_USER     || "root",
  password:           process.env.DB_PASSWORD || "",
  database:           process.env.DB_NAME     || "croptrack_db",
  waitForConnections: true,
  connectionLimit:    10,
});

pool.getConnection()
  .then(async (c) => {
    console.log("✅ MySQL connected");
    c.release();
    // Always reset every admin's password to "admin123" on startup.
    // This guarantees a known-working login regardless of whatever
    // placeholder or stale hash existed before, with no manual SQL
    // or console commands needed.
    try {
      const bcrypt = require("bcryptjs");
      const [admins] = await pool.query("SELECT AdminID, Email FROM admins");
      if (admins.length) {
        const hash = await bcrypt.hash("admin123", 10);
        await pool.query("UPDATE admins SET Password=?", [hash]);
        console.log(`🔧 Reset ${admins.length} admin password(s) → login with password: admin123`);
        admins.forEach(a => console.log(`   - ${a.Email}`));
      }
    } catch (e) {
      console.error("⚠️  Admin password reset skipped:", e.message);
    }
  })
  .catch(e => console.error("❌ MySQL error:", e.message));

module.exports = pool;
