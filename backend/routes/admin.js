const router = require("express").Router();
const db     = require("../config/db");
const { auth, adminOnly } = require("../config/auth");

// GET /api/admin/stats
router.get("/stats", auth, adminOnly, async (req, res) => {
  try {
    const [[{ farmers }]]  = await db.query("SELECT COUNT(*) AS farmers FROM farmer");
    const [[{ reports }]]  = await db.query("SELECT COUNT(*) AS reports FROM detection_report");
    const [[{ pending }]]  = await db.query("SELECT COUNT(*) AS pending FROM detection_report WHERE Status='pending'");
    const [[{ experts }]]  = await db.query("SELECT COUNT(*) AS experts FROM expert");
    const [trends] = await db.query(
      `SELECT d.DiseaseName, d.SeverityLevel, COUNT(r.ReportID) AS cnt
       FROM detection_report r JOIN disease d ON r.DiseaseID=d.DiseaseID
       WHERE r.DetectionDate >= DATE_SUB(CURDATE(), INTERVAL 90 DAY)
       GROUP BY d.DiseaseID ORDER BY cnt DESC LIMIT 6`
    );
    const [byDistrict] = await db.query(
      `SELECT fi.District, COUNT(r.ReportID) AS cnt,
              SUM(CASE WHEN r.Status='pending' THEN 1 ELSE 0 END) AS pending
       FROM detection_report r JOIN field fi ON r.FieldID=fi.FieldID
       GROUP BY fi.District ORDER BY cnt DESC`
    );
    const [expertLoad] = await db.query("CALL ExpertWorkloadReport()");
    res.json({ farmers, reports, pending, experts, trends, byDistrict, expertLoad: expertLoad[0] });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// GET /api/admin/farmer-summary  — JOIN view
router.get("/farmer-summary", auth, adminOnly, async (req, res) => {
  try {
    const [rows] = await db.query("SELECT * FROM vw_farmer_summary ORDER BY TotalReports DESC");
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// GET /api/admin/disease-map  — area disease view
router.get("/disease-map", auth, async (req, res) => {
  try {
    const [rows] = await db.query("SELECT * FROM vw_disease_by_location ORDER BY TotalCases DESC");
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// Fix admin password
router.post("/fix-password", async (req, res) => {
  const bcrypt = require("bcryptjs");
  try {
    const hash = await bcrypt.hash("admin123", 10);
    await db.query("UPDATE admins SET Password=?", [hash]);
    res.json({ message: "✅ All admin passwords set to: admin123" });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

module.exports = router;
