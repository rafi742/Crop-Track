const jwt = require("jsonwebtoken");

const auth = (req, res, next) => {
  const h = req.headers.authorization;
  if (!h?.startsWith("Bearer "))
    return res.status(401).json({ message: "No token." });
  try {
    req.user = jwt.verify(h.split(" ")[1], process.env.JWT_SECRET);
    next();
  } catch { res.status(401).json({ message: "Invalid token." }); }
};

const adminOnly = (req, res, next) => {
  if (req.user?.role === "farmer")
    return res.status(403).json({ message: "Admin only." });
  next();
};

module.exports = { auth, adminOnly };
