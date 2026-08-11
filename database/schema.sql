-- ============================================================
--  SMART CROP DISEASE TRACKING SYSTEM
--  Schema based on Relational Schema Diagram
--  Tables: Farmer, Field, Crop, Disease, Treatment,
--          Expert, Detection_Report
-- ============================================================

DROP DATABASE IF EXISTS croptrack_db;
CREATE DATABASE croptrack_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE croptrack_db;

-- ─────────────────────────────────────────
--  TABLE: farmer
-- ─────────────────────────────────────────
CREATE TABLE farmer (
  FarmerID   INT AUTO_INCREMENT PRIMARY KEY,
  Name       VARCHAR(150) NOT NULL,
  Email      VARCHAR(150) UNIQUE NOT NULL,
  Phone      VARCHAR(20)  NOT NULL,
  Password   VARCHAR(255) NOT NULL,
  Address    VARCHAR(255),
  CreatedAt  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ─────────────────────────────────────────
--  TABLE: admins  (system users)
-- ─────────────────────────────────────────
CREATE TABLE admins (
  AdminID    INT AUTO_INCREMENT PRIMARY KEY,
  Name       VARCHAR(150) NOT NULL,
  Email      VARCHAR(150) UNIQUE NOT NULL,
  Password   VARCHAR(255) NOT NULL,
  Role       ENUM('superadmin','officer','researcher') DEFAULT 'officer',
  CreatedAt  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ─────────────────────────────────────────
--  TABLE: expert
-- ─────────────────────────────────────────
CREATE TABLE expert (
  ExpertID        INT AUTO_INCREMENT PRIMARY KEY,
  ExpertName      VARCHAR(150) NOT NULL,
  Specialization  VARCHAR(150),
  Contact         VARCHAR(100),
  Email           VARCHAR(150),
  CreatedAt       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ─────────────────────────────────────────
--  TABLE: field   (Farmer → Field  1:N)
-- ─────────────────────────────────────────
CREATE TABLE field (
  FieldID    INT AUTO_INCREMENT PRIMARY KEY,
  FarmerID   INT NOT NULL,
  Location   VARCHAR(200) NOT NULL,
  AreaSize   DECIMAL(10,2) COMMENT 'in acres',
  District   VARCHAR(100),
  CreatedAt  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_field_farmer FOREIGN KEY (FarmerID)
    REFERENCES farmer(FarmerID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- ─────────────────────────────────────────
--  TABLE: crop    (Field → Crop  1:N)
-- ─────────────────────────────────────────
CREATE TABLE crop (
  CropID     INT AUTO_INCREMENT PRIMARY KEY,
  CropName   VARCHAR(100) NOT NULL,
  Variety    VARCHAR(100),
  FieldID    INT NOT NULL,
  Season     ENUM('Kharif','Rabi','Zaid','Year-round') DEFAULT 'Kharif',
  SowDate    DATE,
  Status     ENUM('growing','harvested','failed') DEFAULT 'growing',
  CreatedAt  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_crop_field FOREIGN KEY (FieldID)
    REFERENCES field(FieldID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- ─────────────────────────────────────────
--  TABLE: disease
-- ─────────────────────────────────────────
CREATE TABLE disease (
  DiseaseID     INT AUTO_INCREMENT PRIMARY KEY,
  DiseaseName   VARCHAR(150) NOT NULL,
  DiseaseType   ENUM('fungal','bacterial','viral','pest','nutrient') NOT NULL,
  Symptoms      TEXT,
  SeverityLevel ENUM('low','medium','high','critical') DEFAULT 'medium',
  AffectedCrop  VARCHAR(100),
  Description   TEXT,
  CreatedAt     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ─────────────────────────────────────────
--  TABLE: treatment  (Disease → Treatment  1:N)
-- ─────────────────────────────────────────
CREATE TABLE treatment (
  TreatmentID   INT AUTO_INCREMENT PRIMARY KEY,
  DiseaseID     INT NOT NULL,
  TreatmentName VARCHAR(150) NOT NULL,
  Medicine      VARCHAR(200),
  Dosage        VARCHAR(100),
  Description   TEXT,
  CostEstimate  DECIMAL(10,2),
  Effectiveness ENUM('low','medium','high') DEFAULT 'medium',
  CreatedAt     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_treat_disease FOREIGN KEY (DiseaseID)
    REFERENCES disease(DiseaseID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- ─────────────────────────────────────────
--  TABLE: detection_report
--  Central fact table — JOIN hub
--  Farmer → Field → Crop  M:N  Disease
--  Expert advises on report
-- ─────────────────────────────────────────
CREATE TABLE detection_report (
  ReportID       INT AUTO_INCREMENT PRIMARY KEY,
  FieldID        INT NOT NULL,
  CropID         INT NOT NULL,
  DiseaseID      INT NOT NULL,
  ExpertID       INT,
  DetectionDate  DATE NOT NULL DEFAULT (CURDATE()),
  AffectedPct    DECIMAL(5,2) CHECK (AffectedPct BETWEEN 0 AND 100),
  Symptoms       TEXT,
  ImageURL       VARCHAR(255),
  Status         ENUM('pending','verified','resolved') DEFAULT 'pending',
  VerifiedBy     INT,
  VerifiedAt     TIMESTAMP NULL,
  Notes          TEXT,
  CreatedAt      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rpt_field   FOREIGN KEY (FieldID)   REFERENCES field(FieldID)   ON DELETE CASCADE,
  CONSTRAINT fk_rpt_crop    FOREIGN KEY (CropID)    REFERENCES crop(CropID)     ON DELETE CASCADE,
  CONSTRAINT fk_rpt_disease FOREIGN KEY (DiseaseID) REFERENCES disease(DiseaseID) ON DELETE RESTRICT,
  CONSTRAINT fk_rpt_expert  FOREIGN KEY (ExpertID)  REFERENCES expert(ExpertID) ON DELETE SET NULL,
  CONSTRAINT fk_rpt_admin   FOREIGN KEY (VerifiedBy) REFERENCES admins(AdminID) ON DELETE SET NULL
);

-- ─────────────────────────────────────────
--  TABLE: treatment_record
--  Links report ↔ treatment applied
-- ─────────────────────────────────────────
CREATE TABLE treatment_record (
  RecordID     INT AUTO_INCREMENT PRIMARY KEY,
  ReportID     INT NOT NULL,
  TreatmentID  INT NOT NULL,
  AppliedBy    INT,
  AppliedDate  DATE,
  Outcome      ENUM('improving','no_change','worsening','resolved') DEFAULT 'improving',
  Notes        TEXT,
  CreatedAt    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_tr_report    FOREIGN KEY (ReportID)    REFERENCES detection_report(ReportID) ON DELETE CASCADE,
  CONSTRAINT fk_tr_treatment FOREIGN KEY (TreatmentID) REFERENCES treatment(TreatmentID)     ON DELETE RESTRICT,
  CONSTRAINT fk_tr_admin     FOREIGN KEY (AppliedBy)   REFERENCES admins(AdminID)            ON DELETE SET NULL
);

-- ═══════════════════════════════════════════════════════════════
--  INDEXES
-- ═══════════════════════════════════════════════════════════════
CREATE INDEX idx_field_farmer    ON field(FarmerID);
CREATE INDEX idx_crop_field      ON crop(FieldID);
CREATE INDEX idx_rpt_field       ON detection_report(FieldID);
CREATE INDEX idx_rpt_crop        ON detection_report(CropID);
CREATE INDEX idx_rpt_disease     ON detection_report(DiseaseID);
CREATE INDEX idx_rpt_date        ON detection_report(DetectionDate);
CREATE INDEX idx_treat_disease   ON treatment(DiseaseID);

-- ═══════════════════════════════════════════════════════════════
--  VIEWS  (JOIN Operations)
-- ═══════════════════════════════════════════════════════════════

-- VIEW 1: Full report detail (7-table JOIN)
CREATE VIEW vw_report_full AS
SELECT
  r.ReportID,
  r.DetectionDate,
  r.AffectedPct,
  r.Status,
  r.Symptoms        AS ReportSymptoms,
  r.ImageURL,
  -- Farmer info
  f2.FarmerID,
  f2.Name           AS FarmerName,
  f2.Phone          AS FarmerPhone,
  -- Field info
  fi.FieldID,
  fi.Location,
  fi.AreaSize,
  fi.District,
  -- Crop info
  c.CropID,
  c.CropName,
  c.Variety,
  c.Season,
  -- Disease info
  d.DiseaseID,
  d.DiseaseName,
  d.DiseaseType,
  d.SeverityLevel,
  -- Expert info
  e.ExpertID,
  e.ExpertName,
  e.Specialization,
  e.Contact         AS ExpertContact
FROM detection_report r
JOIN field    fi ON r.FieldID   = fi.FieldID
JOIN farmer   f2 ON fi.FarmerID = f2.FarmerID
JOIN crop     c  ON r.CropID    = c.CropID
JOIN disease  d  ON r.DiseaseID = d.DiseaseID
LEFT JOIN expert e ON r.ExpertID = e.ExpertID;

-- VIEW 2: Active disease summary by location
CREATE VIEW vw_disease_by_location AS
SELECT
  fi.District,
  fi.Location,
  d.DiseaseName,
  d.SeverityLevel,
  COUNT(r.ReportID)                        AS TotalCases,
  AVG(r.AffectedPct)                       AS AvgAffectedPct,
  MAX(r.DetectionDate)                     AS LastDetected
FROM detection_report r
JOIN field   fi ON r.FieldID   = fi.FieldID
JOIN disease d  ON r.DiseaseID = d.DiseaseID
WHERE r.Status != 'resolved'
GROUP BY fi.District, fi.Location, d.DiseaseID;

-- VIEW 3: Farmer crop disease summary
CREATE VIEW vw_farmer_summary AS
SELECT
  f.FarmerID,
  f.Name            AS FarmerName,
  f.Phone,
  COUNT(DISTINCT fi.FieldID)  AS TotalFields,
  COUNT(DISTINCT c.CropID)    AS TotalCrops,
  COUNT(DISTINCT r.ReportID)  AS TotalReports,
  SUM(CASE WHEN r.Status='pending'  THEN 1 ELSE 0 END) AS PendingReports,
  SUM(CASE WHEN r.Status='resolved' THEN 1 ELSE 0 END) AS ResolvedReports
FROM farmer f
LEFT JOIN field            fi ON f.FarmerID  = fi.FarmerID
LEFT JOIN crop             c  ON fi.FieldID  = c.FieldID
LEFT JOIN detection_report r  ON c.CropID    = r.CropID
GROUP BY f.FarmerID;

-- ═══════════════════════════════════════════════════════════════
--  STORED PROCEDURES
-- ═══════════════════════════════════════════════════════════════
DELIMITER $$

-- PROC 1: Full report search with JOIN
CREATE PROCEDURE SearchReports(
  IN p_keyword    VARCHAR(100),
  IN p_status     VARCHAR(20),
  IN p_severity   VARCHAR(20),
  IN p_district   VARCHAR(100)
)
BEGIN
  SELECT r.ReportID, r.DetectionDate, r.Status,
         f2.Name AS FarmerName, fi.Location, fi.District,
         c.CropName, d.DiseaseName, d.SeverityLevel,
         e.ExpertName, r.AffectedPct
  FROM detection_report r
  JOIN field   fi ON r.FieldID   = fi.FieldID
  JOIN farmer  f2 ON fi.FarmerID = f2.FarmerID
  JOIN crop    c  ON r.CropID    = c.CropID
  JOIN disease d  ON r.DiseaseID = d.DiseaseID
  LEFT JOIN expert e ON r.ExpertID = e.ExpertID
  WHERE (p_keyword  IS NULL OR d.DiseaseName LIKE CONCAT('%',p_keyword,'%')
                             OR c.CropName   LIKE CONCAT('%',p_keyword,'%')
                             OR f2.Name      LIKE CONCAT('%',p_keyword,'%'))
    AND (p_status   IS NULL OR r.Status       = p_status)
    AND (p_severity IS NULL OR d.SeverityLevel = p_severity)
    AND (p_district IS NULL OR fi.District    = p_district)
  ORDER BY r.DetectionDate DESC;
END$$

-- PROC 2: Expert workload report
CREATE PROCEDURE ExpertWorkloadReport()
BEGIN
  SELECT
    e.ExpertID, e.ExpertName, e.Specialization,
    COUNT(r.ReportID)                          AS TotalAssigned,
    SUM(CASE WHEN r.Status='pending'  THEN 1 ELSE 0 END) AS Pending,
    SUM(CASE WHEN r.Status='resolved' THEN 1 ELSE 0 END) AS Resolved,
    MAX(r.DetectionDate)                       AS LastReport
  FROM expert e
  LEFT JOIN detection_report r ON e.ExpertID = r.ExpertID
  GROUP BY e.ExpertID
  ORDER BY TotalAssigned DESC;
END$$

-- PROC 3: Register farmer (with OUT param)
CREATE PROCEDURE RegisterFarmer(
  IN  p_name    VARCHAR(150),
  IN  p_email   VARCHAR(150),
  IN  p_phone   VARCHAR(20),
  IN  p_address VARCHAR(255),
  IN  p_pwd     VARCHAR(255),
  OUT p_id      INT
)
BEGIN
  INSERT INTO farmer(Name, Email, Phone, Address, Password)
  VALUES(p_name, p_email, p_phone, p_address, p_pwd);
  SET p_id = LAST_INSERT_ID();
END$$

DELIMITER ;

-- ═══════════════════════════════════════════════════════════════
--  TRIGGER: Auto-escalate severity when 5+ cases in same area
-- ═══════════════════════════════════════════════════════════════
DELIMITER $$
CREATE TRIGGER trg_escalate_severity
AFTER INSERT ON detection_report
FOR EACH ROW
BEGIN
  DECLARE case_count INT;
  SELECT COUNT(*) INTO case_count
  FROM detection_report r
  JOIN field fi ON r.FieldID = fi.FieldID
  JOIN field fi2 ON fi.District = fi2.District
  WHERE r.DiseaseID = NEW.DiseaseID
    AND r.Status = 'pending';
  IF case_count >= 5 THEN
    UPDATE disease SET SeverityLevel = 'critical'
    WHERE DiseaseID = NEW.DiseaseID AND SeverityLevel != 'critical';
  END IF;
END$$
DELIMITER ;

-- ═══════════════════════════════════════════════════════════════
--  SEED DATA
-- ═══════════════════════════════════════════════════════════════

-- Admins
INSERT INTO admins (Name, Email, Password, Role) VALUES
('Super Admin',       'admin@croptrack.bd',  '$2b$10$placeholder', 'superadmin'),
('Officer Rana',      'rana@croptrack.bd',   '$2b$10$placeholder', 'officer'),
('Researcher Nadia',  'nadia@croptrack.bd',  '$2b$10$placeholder', 'researcher');

-- Experts
INSERT INTO expert (ExpertName, Specialization, Contact, Email) VALUES
('Dr. Kamal Hossain',  'Plant Pathology',       '01711-111111', 'kamal@agri.bd'),
('Dr. Rina Begum',     'Entomology',            '01722-222222', 'rina@agri.bd'),
('Prof. Salim Ahmed',  'Soil Science',          '01733-333333', 'salim@agri.bd'),
('Dr. Mina Islam',     'Crop Physiology',       '01744-444444', 'mina@agri.bd');

-- Farmers
INSERT INTO farmer (Name, Email, Phone, Address) VALUES
('MD Rafiul Islam',  'rafiul@gmail.com',  '01511-001001', 'Mirpur, Dhaka'),
('Abir Hasan',       'abir@gmail.com',    '01511-002002', 'Gazipur, Dhaka'),
('Nayeem Asfat',     'nayeem@gmail.com',  '01511-003003', 'Comilla'),
('Abdullah Nahid',   'nahid@gmail.com',   '01511-004004', 'Bogura');

-- Fields (Farmer → Field)
INSERT INTO field (FarmerID, Location, AreaSize, District) VALUES
(1, 'Block-A, Mirpur',    3.5,  'Dhaka'),
(1, 'Block-B, Mirpur',    2.0,  'Dhaka'),
(2, 'Kapasia, Gazipur',   5.0,  'Gazipur'),
(3, 'Sadar, Comilla',     4.2,  'Comilla'),
(4, 'Shibganj, Bogura',   6.8,  'Bogura');

-- Crops (Field → Crop)
INSERT INTO crop (CropName, Variety, FieldID, Season, SowDate, Status) VALUES
('Rice',    'BRRI dhan29',   1, 'Kharif',    '2025-06-10', 'growing'),
('Wheat',   'BARI Gom 26',   2, 'Rabi',      '2025-11-15', 'growing'),
('Rice',    'Hybrid SL8',    3, 'Kharif',    '2025-06-20', 'growing'),
('Tomato',  'BARI Tomato 7', 4, 'Rabi',      '2025-10-05', 'growing'),
('Maize',   'BARI Maize 7',  5, 'Year-round','2025-03-01', 'harvested'),
('Jute',    'CVL-1',         1, 'Kharif',    '2025-04-15', 'growing');

-- Diseases
INSERT INTO disease (DiseaseName, DiseaseType, Symptoms, SeverityLevel, AffectedCrop, Description) VALUES
('Rice Blast',            'fungal',    'Diamond-shaped lesions on leaves and nodes',     'high',     'Rice',   'Magnaporthe oryzae fungus; spreads in humid conditions.'),
('Bacterial Leaf Blight', 'bacterial', 'Water-soaked yellowing margins on leaves',       'high',     'Rice',   'Xanthomonas oryzae; thrives in waterlogged fields.'),
('Wheat Rust',            'fungal',    'Orange pustules on leaves and stems',            'critical', 'Wheat',  'Puccinia species; can devastate entire crop.'),
('Tomato Mosaic',         'viral',     'Mosaic pattern, stunted growth, distorted fruits','medium',  'Tomato', 'Transmitted by whitefly and aphids.'),
('Brown Plant Hopper',    'pest',      'Yellowing and drying of plants (hopper burn)',   'critical', 'Rice',   'Nilaparvata lugens; mass outbreak causes complete loss.'),
('Maize Stalk Rot',       'fungal',    'Rotting lower stalk, plant lodging',             'medium',   'Maize',  'Fusarium species; favours stressed crops.'),
('Nitrogen Deficiency',   'nutrient',  'Yellowing of older leaves from tip',             'low',      'General','Insufficient soil nitrogen; fix with urea.');

-- Treatments (Disease → Treatment)
INSERT INTO treatment (DiseaseID, TreatmentName, Medicine, Dosage, Description, CostEstimate, Effectiveness) VALUES
(1,'Tricyclazole Spray',  'Tricyclazole 75%WP', '0.6g/L',    'Spray at tillering stage.',          500,  'high'),
(1,'Propiconazole Spray', 'Tilt 250EC',         '0.5ml/L',   'Alternate if Tricyclazole fails.',    650,  'high'),
(2,'Copper Bactericide',  'Copper Oxychloride', '2.5g/L',    'Spray every 10 days.',               350,  'medium'),
(3,'Propiconazole Spray', 'Tilt 250EC',         '0.5ml/L',   'Two sprays 14 days apart.',          750,  'high'),
(4,'Imidacloprid Seed',   'Gaucho 600FS',       '5ml/kg seed','Treat seed before sowing.',         300,  'medium'),
(5,'Imidacloprid Spray',  'Confidor 200SL',     '0.25ml/L',  'Apply when 1–2 hoppers/tiller.',     600,  'high'),
(6,'Carbendazim Drench',  'Bavistin 50WP',      '1g/L',      'Drench soil around plant base.',     400,  'medium'),
(7,'Urea Top Dressing',   'Urea 46%N',          '50kg/acre', 'Apply in split doses.',              250,  'high');

-- Detection Reports (the M:N join table)
INSERT INTO detection_report (FieldID, CropID, DiseaseID, ExpertID, DetectionDate, AffectedPct, Status, Symptoms) VALUES
(1, 1, 1, 1, '2025-07-15', 35.0, 'pending',  'Diamond lesions visible on leaves'),
(2, 2, 3, 2, '2026-01-10', 60.0, 'verified', 'Orange rust pustules on stems'),
(3, 3, 5, 1, '2025-08-20', 80.0, 'pending',  'Mass hopper burn spreading fast'),
(4, 4, 4, 4, '2026-02-05', 25.0, 'resolved', 'Mosaic patterns on young leaves'),
(5, 5, 6, 3, '2025-05-12', 40.0, 'resolved', 'Stalk rotting at base'),
(1, 1, 2, 2, '2025-09-01', 20.0, 'pending',  'Yellow margins on leaf tips'),
(3, 3, 1, 1, '2025-10-15', 45.0, 'verified', 'Neck blast on panicles');

-- Treatment Records
INSERT INTO treatment_record (ReportID, TreatmentID, AppliedDate, Outcome, Notes) VALUES
(4, 5, '2026-02-08', 'resolved',  'Full recovery after 2 weeks'),
(5, 7, '2025-05-15', 'resolved',  'Soil drench effective'),
(2, 4, '2026-01-15', 'improving', 'Second spray scheduled');
