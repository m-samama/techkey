const functions = require("firebase-functions");
const admin = require("firebase-admin");
const express = require("express");
const multer = require("multer");
const cors = require("cors");
const vision = require("@google-cloud/vision");

admin.initializeApp();
const app = express();
app.use(cors({ origin: true })); // ✅ CORS enable kiya

// Multer config (10MB limit)
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
});

const client = new vision.ImageAnnotatorClient();

app.post("/recognizeKey", upload.single("file"), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: "No file uploaded" });
    }

    const [result] = await client.labelDetection(req.file.buffer);
    const labels = result.labelAnnotations;

    const likelyKey = labels.find((l) =>
      l.description.toLowerCase().includes("key")
    );

    res.json({
      name: likelyKey ? likelyKey.description : "Unknown Key",
      category: "House",
      confidence: likelyKey ? likelyKey.score : 0.0,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: err.message });
  }
});

exports.recognizeKey = functions.https.onRequest(app);
