const express = require('express');
const cors = require('cors');
const { sequelize, User, Complaint, StatusHistory, generateReferenceNumber, initDatabase, bcrypt } = require('../database/schema');

const app = express();
const PORT = 3001;

app.use(cors());
app.use(express.json());

initDatabase();

// Auto-approval limit
const AUTO_LIMIT = 50;

// Submit dispute
app.post('/api/complaints', async (req, res) => {
  try {
    const { consumer_email, consumer_name, dispute_type, amount, description } = req.body;
    
    const refNum = generateReferenceNumber();
    const amountNum = parseFloat(amount) || 0;
    
    // Determine status
    let status = 'submitted';
    let message = 'Under review';
    
    if (amountNum > 0 && amountNum < AUTO_LIMIT) {
      status = 'resolved';
      message = 'Auto-approved!';
    }
    
    const complaint = await Complaint.create({
      reference_number: refNum,
      consumer_email,
      consumer_name,
      dispute_type,
      amount: amountNum,
      description,
      status
    });
    
    res.json({ 
      success: true, 
      reference_number: refNum,
      auto_approved: status === 'resolved',
      status,
      message
    });
  } catch (error) {
    console.error('Error:', error.message);
    res.status(500).json({ error: error.message });
  }
});

// Get all complaints
app.get('/api/admin/complaints', async (req, res) => {
  const complaints = await Complaint.findAll({ order: [['createdAt', 'DESC']] });
  res.json(complaints);
});

// Update status
app.put('/api/admin/complaints/:id/status', async (req, res) => {
  const complaint = await Complaint.findByPk(req.params.id);
  if (!complaint) return res.status(404).json({ error: 'Not found' });
  
  await complaint.update({ status: req.body.status });
  res.json({ success: true });
});

// Get stats
app.get('/api/admin/stats', async (req, res) => {
  const total = await Complaint.count();
  const pending = await Complaint.count({ where: { status: 'submitted' } });
  const resolved = await Complaint.count({ where: { status: 'resolved' } });
  res.json({ total, pending, resolved });
});

app.listen(PORT, () => {
  console.log(`🚀 Server on http://localhost:${PORT}`);
  console.log(`✅ Auto-approval under $${AUTO_LIMIT}`);
});
