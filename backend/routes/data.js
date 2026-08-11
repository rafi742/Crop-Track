const router = require("express").Router();
const db     = require("../config/db");
const { auth, adminOnly } = require("../config/auth");

// ── FIELDS ────────────────────────────────────────────────────
router.get("/fields", auth, async (req, res) => {
  try {
    const farmerID = req.user.role === "farmer" ? req.user.id : null;
    const [rows] = farmerID
      ? await db.query("SELECT * FROM field WHERE FarmerID=? ORDER BY CreatedAt DESC", [farmerID])
      : await db.query(`SELECT fi.*, f.Name AS FarmerName FROM field fi JOIN farmer f ON fi.FarmerID=f.FarmerID ORDER BY fi.CreatedAt DESC`);
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.post("/fields", auth, async (req, res) => {
  const { Location, AreaSize, District } = req.body;
  if (!Location) return res.status(400).json({ message: "Location required." });
  try {
    const [r] = await db.query(
      "INSERT INTO field(FarmerID,Location,AreaSize,District) VALUES(?,?,?,?)",
      [req.user.id, Location, AreaSize||null, District||null]
    );
    res.status(201).json({ message: "Field added.", FieldID: r.insertId });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.delete("/fields/:id", auth, async (req, res) => {
  try {
    await db.query("DELETE FROM field WHERE FieldID=? AND FarmerID=?", [req.params.id, req.user.id]);
    res.json({ message: "Field deleted." });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// ── CROPS ─────────────────────────────────────────────────────
router.get("/crops", auth, async (req, res) => {
  try {
    const farmerID = req.user.role === "farmer" ? req.user.id : null;
    const [rows] = farmerID
      ? await db.query(
          `SELECT c.*, fi.Location, fi.District FROM crop c
           JOIN field fi ON c.FieldID=fi.FieldID
           WHERE fi.FarmerID=? ORDER BY c.CreatedAt DESC`, [farmerID])
      : await db.query(
          `SELECT c.*, fi.Location, fi.District, f.Name AS FarmerName FROM crop c
           JOIN field fi ON c.FieldID=fi.FieldID
           JOIN farmer f ON fi.FarmerID=f.FarmerID
           ORDER BY c.CreatedAt DESC`);
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.post("/crops", auth, async (req, res) => {
  const { CropName, Variety, FieldID, Season, SowDate } = req.body;
  if (!CropName || !FieldID) return res.status(400).json({ message: "CropName, FieldID required." });
  try {
    const [r] = await db.query(
      "INSERT INTO crop(CropName,Variety,FieldID,Season,SowDate) VALUES(?,?,?,?,?)",
      [CropName, Variety||null, FieldID, Season||"Kharif", SowDate||null]
    );
    res.status(201).json({ message: "Crop added.", CropID: r.insertId });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.put("/crops/:id", auth, async (req, res) => {
  const { CropName, Variety, Season, SowDate, Status } = req.body;
  try {
    await db.query(
      "UPDATE crop SET CropName=?,Variety=?,Season=?,SowDate=?,Status=? WHERE CropID=?",
      [CropName, Variety, Season, SowDate, Status, req.params.id]
    );
    res.json({ message: "Updated." });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.delete("/crops/:id", auth, async (req, res) => {
  try {
    await db.query("DELETE FROM crop WHERE CropID=?", [req.params.id]);
    res.json({ message: "Crop deleted." });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// ── DISEASES ──────────────────────────────────────────────────
router.get("/diseases", async (req, res) => {
  try {
    const { search = "" } = req.query;
    const [rows] = search
      ? await db.query(
          "SELECT * FROM disease WHERE DiseaseName LIKE ? OR AffectedCrop LIKE ? ORDER BY SeverityLevel DESC",
          [`%${search}%`, `%${search}%`])
      : await db.query("SELECT * FROM disease ORDER BY SeverityLevel DESC");
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.get("/diseases/:id", async (req, res) => {
  try {
    const [[d]] = await db.query("SELECT * FROM disease WHERE DiseaseID=?", [req.params.id]);
    if (!d) return res.status(404).json({ message: "Not found." });
    const [treatments] = await db.query(
      "SELECT * FROM treatment WHERE DiseaseID=? ORDER BY Effectiveness DESC", [req.params.id]);
    res.json({ ...d, treatments });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.post("/diseases", auth, adminOnly, async (req, res) => {
  const { DiseaseName, DiseaseType, Symptoms, SeverityLevel, AffectedCrop, Description } = req.body;
  if (!DiseaseName || !DiseaseType) return res.status(400).json({ message: "Required fields missing." });
  try {
    const [r] = await db.query(
      "INSERT INTO disease(DiseaseName,DiseaseType,Symptoms,SeverityLevel,AffectedCrop,Description) VALUES(?,?,?,?,?,?)",
      [DiseaseName, DiseaseType, Symptoms||null, SeverityLevel||"medium", AffectedCrop||null, Description||null]
    );
    res.status(201).json({ message: "Disease added.", DiseaseID: r.insertId });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

// ── EXPERTS ───────────────────────────────────────────────────
router.get("/experts", async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT e.*, COUNT(r.ReportID) AS TotalReports
       FROM expert e LEFT JOIN detection_report r ON e.ExpertID=r.ExpertID
       GROUP BY e.ExpertID ORDER BY TotalReports DESC`
    );
    res.json(rows);
  } catch (e) { res.status(500).json({ message: e.message }); }
});

router.post("/experts", auth, adminOnly, async (req, res) => {
  const { ExpertName, Specialization, Contact, Email } = req.body;
  if (!ExpertName) return res.status(400).json({ message: "ExpertName required." });
  try {
    const [r] = await db.query(
      "INSERT INTO expert(ExpertName,Specialization,Contact,Email) VALUES(?,?,?,?)",
      [ExpertName, Specialization||null, Contact||null, Email||null]
    );
    res.status(201).json({ message: "Expert added.", ExpertID: r.insertId });
  } catch (e) { res.status(500).json({ message: e.message }); }
});

module.exports = router;
