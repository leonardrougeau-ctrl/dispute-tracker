const { Sequelize, DataTypes } = require('sequelize');
const path = require('path');
const bcrypt = require('bcrypt');

const sequelize = new Sequelize({
  dialect: 'sqlite',
  storage: path.join(__dirname, 'dispute_tracker.sqlite'),
  logging: false
});

const User = sequelize.define('User', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  email: { type: DataTypes.STRING, allowNull: false, unique: true },
  password_hash: { type: DataTypes.STRING, allowNull: false },
  full_name: { type: DataTypes.STRING, allowNull: false },
  role: { type: DataTypes.STRING, defaultValue: 'consumer' }
}, { timestamps: false });

const Complaint = sequelize.define('Complaint', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  reference_number: { type: DataTypes.STRING, unique: true },
  consumer_email: { type: DataTypes.STRING, allowNull: false },
  consumer_name: { type: DataTypes.STRING, allowNull: false },
  dispute_type: { type: DataTypes.STRING, allowNull: false },
  amount: { type: DataTypes.FLOAT },
  description: { type: DataTypes.TEXT, allowNull: false },
  status: { type: DataTypes.STRING, defaultValue: 'submitted' }
}, { timestamps: false });

const StatusHistory = sequelize.define('StatusHistory', {
  id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  complaint_id: { type: DataTypes.INTEGER },
  old_status: { type: DataTypes.STRING },
  new_status: { type: DataTypes.STRING },
  changed_by: { type: DataTypes.STRING },
  notes: { type: DataTypes.TEXT }
}, { timestamps: false });

function generateReferenceNumber() {
  return 'DFS-' + Date.now().toString().slice(-8) + '-' + Math.floor(Math.random() * 1000);
}

async function initDatabase() {
  await sequelize.sync({ force: true });
  console.log('✅ Database ready');
  
  const defaultPassword = await bcrypt.hash('password123', 10);
  await User.findOrCreate({
    where: { email: 'csr@bank.com' },
    defaults: { email: 'csr@bank.com', password_hash: defaultPassword, full_name: 'CSR User', role: 'csr' }
  });
}

module.exports = { sequelize, User, Complaint, StatusHistory, generateReferenceNumber, initDatabase, bcrypt };
