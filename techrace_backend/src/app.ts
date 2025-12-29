import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import authRoutes from './routes/authRoutes';

const app = express();

// Middleware
app.use(cors()); // Allow Flutter app to connect
app.use(helmet()); // Security headers
app.use(express.json()); // Parse JSON bodies

// Routes
app.use('/api', authRoutes);

// Health Check (For you to test in browser)
app.get('/', (req, res) => {
  res.send('Techrace 2026 Backend System: ONLINE');
});

const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
  console.log(`🚀 Server running on port ${PORT}`);
});