require("dotenv").config();
const express = require("express");
const cors    = require("cors");
const path    = require("path");
const fs      = require("fs");

const app = express();
if (!fs.existsSync("uploads")) fs.mkdirSync("uploads");

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use("/uploads", express.static(path.join(__dirname, "uploads")));

app.use("/api/auth",    require("./routes/auth"));
app.use("/api/reports", require("./routes/reports"));
app.use("/api",         require("./routes/data"));
app.use("/api/admin",   require("./routes/admin"));

app.get("/api/health", (_, res) => res.json({ status: "ok" }));
app.get("/", (_, res) => res.sendFile(path.join(__dirname, "../frontend/home.html")));
app.use(express.static(path.join(__dirname, "../frontend")));
app.get("*", (_, res) => res.sendFile(path.join(__dirname, "../frontend/index.html")));
app.use((err, _, res, __) => res.status(500).json({ message: err.message }));

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => console.log(`🚀 http://localhost:${PORT}`));
