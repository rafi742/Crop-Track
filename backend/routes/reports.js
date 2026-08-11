const router = require("express").Router();
const multer = require("multer");
const path   = require("path");
const db     = require("../config/db");
const { auth, adminOnly } = require("../config/auth");

const upload = multer({
  storage: multer.diskStorage({
    destination: (_, __, cb) => cb(null, "uploads/"),
    filename:    (_, f, cb) => cb(null, `rpt_${Date.now()}${path.extname(f.originalname)}`),
  }),
  limits: { fileSize: 5 * 1024 * 1024 },
});

// GET /api/reports?search=&status=&severity=&district=
router.get("/", auth, async (req, res) => {
  try {
    const { search = "", status = "", severity = "", district = "" } = req.query;
    let where = ["1=1"];
    let params = [];

    if (req.user.role === "farmer") {
      where.push("fi.FarmerID = ?"); params.push(req.user.id);
    }
    if (search)   { where.push("(d.DiseaseName LIKE ? OR c.CropName LIKE ? OR f.Name LIKE ?)"); params.push(`%${search}%`,`%${search}%`,`%${search}%`); }
    if (status)   { where.push("r.Status = ?");        params.push(status); }
    if (severity) { where.push("d.SeverityLevel = ?"); params.push(severity); }
    if (district) { where.push("fi.District = ?");     params.push(district); }

    const [rows] = await db.query(
      `SELECT r.ReportID, r.DetectionDate, r.AffectedPct, r.Status,
              f.FarmerID, f.Name AS FarmerName, f.Phone,
              fi.FieldID, fi.Location, fi.District, fi.AreaSize,
              c.CropID, c.CropName, c.Variety, c.Season,
              d.DiseaseID, d.DiseaseName, d.DiseaseType, d.SeverityLevel,
              e.ExpertName, e.Specialization, e.Contact AS ExpertContact
       FROM detection_report r
       JOIN field   fi ON r.FieldID   = fi.FieldID
       JOIN farmer  f  ON fi.FarmerID = f.FarmerID
       JOIN crop    c  ON r.CropID    = c.CropID
       JOIN disease d  ON r.DiseaseID = d.DiseaseID
       LEFT JOIN expert e ON r.ExpertID = e.ExpertID
       WHERE ${where.join(" AND ")}
       ORDER BY r.DetectionDate DESC`,
      params
    );
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// GET /api/reports/:id  — full detail with treatments
router.get("/:id", auth, async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT r.*, f.Name AS FarmerName, f.Phone,
              fi.Location, fi.District, fi.AreaSize,
              c.CropName, c.Variety, c.Season,
              d.DiseaseName, d.DiseaseType, d.SeverityLevel, d.Symptoms AS DiseaseSymptoms,
              e.ExpertName, e.Specialization, e.Contact AS ExpertContact
       FROM detection_report r
       JOIN field   fi ON r.FieldID   = fi.FieldID
       JOIN farmer  f  ON fi.FarmerID = f.FarmerID
       JOIN crop    c  ON r.CropID    = c.CropID
       JOIN disease d  ON r.DiseaseID = d.DiseaseID
       LEFT JOIN expert e ON r.ExpertID = e.ExpertID
       WHERE r.ReportID = ?`, [req.params.id]
    );
    if (!rows.length) return res.status(404).json({ message: "Not found." });
    const [treatments] = await db.query(
      `SELECT t.*, tr.AppliedDate, tr.Outcome, tr.Notes AS TreatNotes
       FROM treatment_record tr
       JOIN treatment t ON tr.TreatmentID = t.TreatmentID
       WHERE tr.ReportID = ?`, [req.params.id]
    );
    res.json({ ...rows[0], treatments });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// POST /api/reports  — farmer submits
router.post("/", auth, upload.single("image"), async (req, res) => {
  const { FieldID, CropID, DiseaseID, ExpertID, AffectedPct, Symptoms, DetectionDate } = req.body;
  if (!FieldID || !CropID || !DiseaseID)
    return res.status(400).json({ message: "FieldID, CropID, DiseaseID required." });
  const ImageURL = req.file ? `/uploads/${req.file.filename}` : null;
  try {
    const [r] = await db.query(
      `INSERT INTO detection_report(FieldID,CropID,DiseaseID,ExpertID,AffectedPct,Symptoms,ImageURL,DetectionDate)
       VALUES(?,?,?,?,?,?,?,?)`,
      [FieldID, CropID, DiseaseID, ExpertID||null, AffectedPct||null, Symptoms||null, ImageURL,
       DetectionDate || new Date().toISOString().split("T")[0]]
    );
    res.status(201).json({ message: "Report submitted.", ReportID: r.insertId });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// PATCH /api/reports/:id/status  — admin verify/resolve
router.patch("/:id/status", auth, adminOnly, async (req, res) => {
  const { status } = req.body;
  if (!["pending","verified","resolved"].includes(status))
    return res.status(400).json({ message: "Invalid status." });
  try {
    await db.query(
      "UPDATE detection_report SET Status=?, VerifiedBy=?, VerifiedAt=NOW() WHERE ReportID=?",
      [status, req.user.id, req.params.id]
    );
    res.json({ message: `Marked as ${status}.` });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// POST /api/reports/:id/treatment  — admin applies treatment
router.post("/:id/treatment", auth, adminOnly, async (req, res) => {
  const { TreatmentID, AppliedDate, Outcome, Notes } = req.body;
  if (!TreatmentID) return res.status(400).json({ message: "TreatmentID required." });
  try {
    await db.query(
      `INSERT INTO treatment_record(ReportID,TreatmentID,AppliedBy,AppliedDate,Outcome,Notes)
       VALUES(?,?,?,?,?,?)`,
      [req.params.id, TreatmentID, req.user.id, AppliedDate||null, Outcome||"improving", Notes||null]
    );
    res.status(201).json({ message: "Treatment applied." });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

module.exports = router;
