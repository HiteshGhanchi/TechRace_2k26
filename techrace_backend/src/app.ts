import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import authRoutes from './routes/authRoutes';
import userRoutes from './routes/userRoutes';
import gameRoutes from './routes/gameRoutes';
import adminRoutes from './routes/adminRoutes';

const app = express();

app.use(cors()); 
app.use(helmet()); // Security headers -> OWASP compliance
app.use(express.json()); 

app.use('/api/auth', authRoutes);
app.use('/api/user', userRoutes);
app.use('/api/game', gameRoutes);   
app.use('/api/admin', adminRoutes);

app.get('/', (req, res) => {
  res.send('Techrace 2026 Backend System: ONLINE');
});

const PORT = process.env.PORT || 5000;

app.listen(Number(PORT), '0.0.0.0', () => {
  console.log(`🚀 Server running on port ${PORT}`);
});