const express = require('express');
const cors = require('cors');
const sqlite3 = require('sqlite3').verbose();
const path = require('path');
const bcrypt = require('bcrypt');

const app = express();
const PORT = 3001;

app.use(cors());
app.use(express.json());

// Setup database
const db = new sqlite3.Database(path.join(__dirname, '../database/dispute_tracker.sqlite'));

// Initialize database with users table
db.serialize(() => {
  // Create users table
  db.run(`CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT DEFAULT 'csr'
  )`);
  
  // Create complaints table
  db.run(`CREATE TABLE IF NOT EXISTS complaints (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    reference_number TEXT UNIQUE NOT NULL,
    consumer_email TEXT NOT NULL,
    consumer_name TEXT NOT NULL,
    consumer_phone TEXT,
    dispute_type TEXT NOT NULL,
    amount REAL,
    description TEXT NOT NULL,
    status TEXT DEFAULT 'submitted',
    created_by_csr_id INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  )`);
  
  console.log('✅ Database ready');
  
  // Create default CSR user if not exists
  bcrypt.hash('password123', 10, (err, hash) => {
    if (!err) {
      db.run(`INSERT OR IGNORE INTO users (email, password_hash, full_name, role) 
              VALUES (?, ?, ?, ?)`, 
              ['csr@bank.com', hash, 'CSR User', 'csr']);
      db.run(`INSERT OR IGNORE INTO users (email, password_hash, full_name, role) 
              VALUES (?, ?, ?, ?)`, 
              ['admin@bank.com', hash, 'Admin User', 'admin']);
      console.log('✅ Default users created');
    }
  });
});

function generateReferenceNumber() {
  return 'DFS-' + Date.now().toString().slice(-8) + '-' + Math.floor(Math.random() * 1000);
}

const AUTO_LIMIT = 50;

// ============= AUTHENTICATION =============
app.post('/api/auth/login', (req, res) => {
  const { email, password } = req.body;
  
  db.get('SELECT * FROM users WHERE email = ?', [email], async (err, user) => {
    if (err) return res.status(500).json({ error: err.message });
    if (!user) return res.status(401).json({ error: 'Invalid credentials' });
    
    const valid = await bcrypt.compare(password, user.password_hash);
    if (!valid) return res.status(401).json({ error: 'Invalid credentials' });
    
    res.json({
      success: true,
      user: {
        id: user.id,
        email: user.email,
        full_name: user.full_name,
        role: user.role
      }
    });
  });
});

// ============= CUSTOMER SELF-SERVICE =============
app.post('/api/complaints', (req, res) => {
  const { consumer_email, consumer_name, dispute_type, amount, description } = req.body;
  
  const refNum = generateReferenceNumber();
  const amountNum = parseFloat(amount) || 0;
  
  let status = 'submitted';
  let autoApproved = false;
  
  if (amountNum > 0 && amountNum < AUTO_LIMIT) {
    status = 'resolved';
    autoApproved = true;
  }
  
  db.run(`INSERT INTO complaints (reference_number, consumer_email, consumer_name, dispute_type, amount, description, status)
          VALUES (?, ?, ?, ?, ?, ?, ?)`,
          [refNum, consumer_email, consumer_name, dispute_type, amountNum, description, status],
          function(err) {
            if (err) {
              console.error('Error:', err.message);
              return res.status(500).json({ error: err.message });
            }
            
            res.json({
              success: true,
              reference_number: refNum,
              auto_approved: autoApproved,
              status: status,
              message: autoApproved ? '✅ Auto-approved! Refund processed.' : 'Under review'
            });
          });
});

// ============= CSR PORTAL =============
app.post('/api/complaints/csr', (req, res) => {
  const { consumer_name, consumer_email, consumer_phone, dispute_type, amount, description, created_by_csr_id } = req.body;
  
  const refNum = generateReferenceNumber();
  const amountNum = parseFloat(amount) || 0;
  
  db.run(`INSERT INTO complaints (reference_number, consumer_email, consumer_name, consumer_phone, dispute_type, amount, description, status, created_by_csr_id)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [refNum, consumer_email, consumer_name, consumer_phone, dispute_type, amountNum, description, 'submitted', created_by_csr_id],
          function(err) {
            if (err) {
              console.error('Error:', err.message);
              return res.status(500).json({ error: err.message });
            }
            
            res.json({
              success: true,
              reference_number: refNum,
              message: 'Dispute filed by CSR'
            });
          });
});

// ============= TRACKING =============
app.get('/api/complaints/:ref', (req, res) => {
  const ref = req.params.ref;
  
  db.get('SELECT * FROM complaints WHERE reference_number = ?', [ref], (err, row) => {
    if (err) return res.status(500).json({ error: err.message });
    if (!row) return res.status(404).json({ error: 'Dispute not found' });
    res.json(row);
  });
});

// ============= ADMIN =============
app.get('/api/admin/complaints', (req, res) => {
  db.all('SELECT * FROM complaints ORDER BY created_at DESC', [], (err, rows) => {
    if (err) return res.status(500).json({ error: err.message });
    res.json(rows);
  });
});

app.put('/api/admin/complaints/:id/status', (req, res) => {
  const { id } = req.params;
  const { status } = req.body;
  
  db.run('UPDATE complaints SET status = ? WHERE id = ?', [status, id], function(err) {
    if (err) return res.status(500).json({ error: err.message });
    res.json({ success: true });
  });
});

app.get('/api/admin/stats', (req, res) => {
  db.get('SELECT COUNT(*) as total FROM complaints', [], (err, totalRow) => {
    db.get("SELECT COUNT(*) as pending FROM complaints WHERE status = 'submitted'", [], (err, pendingRow) => {
      db.get("SELECT COUNT(*) as resolved FROM complaints WHERE status = 'resolved'", [], (err, resolvedRow) => {
        res.json({
          total: totalRow?.total || 0,
          pending: pendingRow?.pending || 0,
          resolved: resolvedRow?.resolved || 0
        });
      });
    });
  });
});

app.listen(PORT, () => {
  console.log(`🚀 Server running on http://localhost:${PORT}`);
  console.log(`✅ Auto-approval for disputes under $${AUTO_LIMIT}`);
  console.log(`✅ CSR login: csr@bank.com / password123`);
  console.log(`✅ Admin login: admin@bank.com / password123`);
});
