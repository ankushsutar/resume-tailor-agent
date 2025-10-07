import express from "express";
import cors from "cors";
import morgan from "morgan";
import dotenv from "dotenv";
import path from "path";
import { fileURLToPath } from "url";
import routes from "./routes.js";

dotenv.config();

const app = express();
app.use(cors({ origin: "*"}));
app.use(express.json({ limit: "2mb" }));
app.use(express.urlencoded({ extended: true }));
app.use(morgan("dev"));

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Static serve exports for downloads
app.use("/exports", express.static(path.join(__dirname, "../exports")));

app.get("/health", (_req, res) => res.send("OK"));
app.use("/", routes);

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`Resume Tailoring Agent API running on port ${PORT}`);
});
