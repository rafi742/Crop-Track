const router  = require("express").Router();
const bcrypt  = require("bcryptjs");
const jwt     = require("jsonwebtoken");
const db      = require("../config/db");

const sign = p => jwt.sign(p, process.env.JWT_SECRET, { expiresIn: "7d" });

// Farmer Register
router.post("/farmer/register", async (req, res) => {
  const { Name, Email, Phone, Address, Password } = req.body;
  if (!Name || !Email || !Phone || !Password)
    return res.status(400).json({ message: "All fields required." });
  try {
    const [ex] = await db.query("SELECT FarmerID FROM farmer WHERE Email=?", [Email]);
    if (ex.length) return res.status(409).json({ message: "Email already registered." });
    const hash = await bcrypt.hash(Password, 10);
    const [r] = await db.query(
      "INSERT INTO farmer(Name,Email,Phone,Address,Password) VALUES(?,?,?,?,?)",
      [Name, Email, Phone, Address || "", hash]
    );
    res.status(201).json({ token: sign({ id: r.insertId, role: "farmer", name: Name }), id: r.insertId, name: Name, role: "farmer" });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// Farmer Login
router.post("/farmer/login", async (req, res) => {
  const Email = (req.body.Email || "").trim();
  const Password = (req.body.Password || "").trim();
  try {
    const [rows] = await db.query("SELECT * FROM farmer WHERE Email=?", [Email]);
    if (!rows.length || !(await bcrypt.compare(Password, rows[0].Password)))
      return res.status(401).json({ message: "Invalid credentials." });
    const f = rows[0];
    res.json({ token: sign({ id: f.FarmerID, role: "farmer", name: f.Name }), id: f.FarmerID, name: f.Name, role: "farmer" });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// Admin Login
router.post("/admin/login", async (req, res) => {
  const Email = (req.body.Email || "").trim();
  const Password = (req.body.Password || "").trim();
  try {
    const [rows] = await db.query("SELECT * FROM admins WHERE Email=?", [Email]);
    if (!rows.length || !(await bcrypt.compare(Password, rows[0].Password)))
      return res.status(401).json({ message: "Invalid credentials." });
    const a = rows[0];
    res.json({ token: sign({ id: a.AdminID, role: a.Role, name: a.Name }), id: a.AdminID, name: a.Name, role: a.Role });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

module.exports = router;
